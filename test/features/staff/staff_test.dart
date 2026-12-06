import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/network/paginated.dart';
import 'package:stokogen_mobile/features/auth/domain/entities/user.dart';
import 'package:stokogen_mobile/features/staff/data/models/staff_models.dart';
import 'package:stokogen_mobile/features/staff/domain/entities/shift.dart';
import 'package:stokogen_mobile/features/staff/domain/entities/staff_member.dart';
import 'package:stokogen_mobile/features/staff/domain/repositories/staff_repository.dart';
import 'package:stokogen_mobile/features/staff/domain/usecases/staff_usecases.dart';
import 'package:stokogen_mobile/features/staff/presentation/bloc/paged_cubit.dart';
import 'package:stokogen_mobile/features/staff/presentation/bloc/shifts_cubit.dart';
import 'package:stokogen_mobile/features/staff/presentation/bloc/staff_list_cubit.dart';
import 'package:stokogen_mobile/features/staff/presentation/utils/branch_time.dart';

class _StaffRepo extends Mock implements StaffRepository {}

class _ShiftRepo extends Mock implements ShiftRepository {}

StaffMember _m(String id) => StaffMember(
  id: id,
  fullName: 'N$id',
  email: '$id@x.com',
  role: UserRole.cashier,
  active: true,
);

void main() {
  group('models', () {
    test('StaffModel parses and maps roles/status', () {
      final s = StaffModel.fromJson({
        'id': '1',
        'full_name': 'Mina',
        'email': 'm@x.com',
        'role': 'MANAGER',
        'status': 'inactive',
        'branch_id': 'b1',
        'join_date': '2026-10-22',
      });
      expect(s.role, UserRole.manager);
      expect(s.active, isFalse);
      expect(
        StaffModel.roleToApi(UserRole.warehouseIncharge),
        'WAREHOUSE_INCHARGE',
      );
    });

    test('StaffModel.toJson omits empty phone and branch for admins', () {
      final j = StaffModel.toJson(
        const StaffInput(
          fullName: ' A ',
          email: 'a@b.com',
          role: UserRole.businessAdmin,
          active: true,
          joinDate: '2026-10-22',
          phone: ' ',
        ),
      );
      expect(j.containsKey('phone'), isFalse);
      expect(j.containsKey('branch_id'), isFalse);
      expect(j['full_name'], 'A');
    });

    test('ShiftModel trims HH:mm:ss and detects overnight', () {
      final s = ShiftModel.fromJson({
        'id': 's',
        'staff': {'id': 'st', 'full_name': 'Wasim', 'role': 'WAITER'},
        'date': '2026-10-22',
        'start_time': '22:00:00',
        'end_time': '06:00:00',
        'break_minutes': 30,
        'scheduled_minutes': 450,
      });
      expect(s.startTime, '22:00');
      expect(s.endsNextDay, isTrue);
      expect(s.staffName, 'Wasim');
    });

    test('AttendanceModel parses UTC and open state', () {
      final a = AttendanceModel.fromJson({
        'id': 'a',
        'staff': {'id': 'st', 'full_name': 'Kamal'},
        'clock_in': '2026-10-21T22:46:37Z',
        'clock_out': null,
        'source': 'SELF',
        'worked_minutes': 0,
        'late_minutes': 10,
      });
      expect(a.isOpen, isTrue);
      expect(a.clockIn.isUtc, isTrue);
      expect(a.lateMinutes, 10);
    });
  });

  group('BranchTime', () {
    test('converts UTC to Asia/Dhaka and back', () {
      final utc = DateTime.utc(2026, 10, 21, 22, 46);
      final local = BranchTime.toLocal(utc, 'Asia/Dhaka');
      expect(local.hour, 4);
      expect(local.day, 22);
      expect(BranchTime.toUtc(local, 'Asia/Dhaka'), utc);
    });

    test('unknown zone falls back to UTC; durations format', () {
      expect(
        BranchTime.toLocal(DateTime.utc(2026, 1, 1, 5), 'Nope/Zone').hour,
        5,
      );
      expect(BranchTime.duration(485), '8h 05m');
      expect(BranchTime.duration(45), '45m');
      expect(BranchTime.hm12('17:30'), '5:30 PM');
    });
  });

  group('StaffListCubit', () {
    late _StaffRepo repo;
    setUp(() => repo = _StaffRepo());

    StaffListCubit build() => StaffListCubit(
      getStaff: GetStaffPageUseCase(repo),
      deleteStaff: DeleteStaffUseCase(repo),
      resendLogin: ResendStaffLoginUseCase(repo),
      branchId: 'b1',
    );

    blocTest<StaffListCubit, PagedState<StaffMember>>(
      'load -> loading then success; loadMore appends',
      build: () {
        when(
          () => repo.getStaff(page: 1, search: '', role: null, branchId: 'b1'),
        ).thenAnswer(
          (_) async => Right(
            Paginated(items: [_m('1')], count: 2, page: 1, hasNext: true),
          ),
        );
        when(
          () => repo.getStaff(page: 2, search: '', role: null, branchId: 'b1'),
        ).thenAnswer(
          (_) async => Right(
            Paginated(items: [_m('2')], count: 2, page: 2, hasNext: false),
          ),
        );
        return build();
      },
      act: (c) async {
        await c.load();
        await c.loadMore();
      },
      verify: (c) {
        expect(c.state.items.map((e) => e.id), ['1', '2']);
        expect(c.state.hasNext, isFalse);
        expect(c.state.status, PagedStatus.success);
      },
    );

    blocTest<StaffListCubit, PagedState<StaffMember>>(
      'empty result -> empty status',
      build: () {
        when(
          () => repo.getStaff(page: 1, search: '', role: null, branchId: 'b1'),
        ).thenAnswer((_) async => const Right(Paginated.empty()));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) => expect(c.state.status, PagedStatus.empty),
    );

    blocTest<StaffListCubit, PagedState<StaffMember>>(
      'failure -> error status with message',
      build: () {
        when(
          () => repo.getStaff(page: 1, search: '', role: null, branchId: 'b1'),
        ).thenAnswer((_) async => const Left(NetworkFailure()));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, PagedStatus.error);
        expect(c.state.error, isNotNull);
      },
    );

    blocTest<StaffListCubit, PagedState<StaffMember>>(
      'setRole reloads with the role filter',
      build: () {
        when(
          () => repo.getStaff(
            page: 1,
            search: '',
            role: 'CASHIER',
            branchId: 'b1',
          ),
        ).thenAnswer(
          (_) async => Right(
            Paginated(items: [_m('9')], count: 1, page: 1, hasNext: false),
          ),
        );
        return build();
      },
      act: (c) => c.setRole('CASHIER'),
      wait: const Duration(milliseconds: 50),
      verify: (c) => expect(c.state.items.single.id, '9'),
    );

    test('delete returns message on failure and null on success', () async {
      when(
        () => repo.deleteStaff('x'),
      ).thenAnswer((_) async => const Left(ForbiddenFailure('No.')));
      final c = build();
      expect(await c.delete('x'), 'No.');
      when(
        () => repo.deleteStaff('y'),
      ).thenAnswer((_) async => const Right(unit));
      when(
        () => repo.getStaff(page: 1, search: '', role: null, branchId: 'b1'),
      ).thenAnswer((_) async => const Right(Paginated.empty()));
      expect(await c.delete('y'), isNull);
      await c.close();
    });
  });

  group('ShiftsCubit', () {
    test('week is Monday-Sunday and navigation moves by 7 days', () async {
      final repo = _ShiftRepo();
      when(
        () => repo.getShifts(
          page: any(named: 'page'),
          dateFrom: any(named: 'dateFrom'),
          dateTo: any(named: 'dateTo'),
          branchId: any(named: 'branchId'),
          staffId: any(named: 'staffId'),
        ),
      ).thenAnswer((_) async => const Right(Paginated<Shift>.empty()));
      final c = ShiftsCubit(
        getShifts: GetShiftsUseCase(repo),
        deleteShift: DeleteShiftUseCase(repo),
        branchId: 'b1',
        today: DateTime(2026, 10, 22), // Thursday
      );
      expect(c.weekStart, DateTime(2026, 10, 19));
      expect(c.weekEnd, DateTime(2026, 10, 25));
      c.shiftWeek(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.weekStart, DateTime(2026, 10, 26));
      verify(
        () => repo.getShifts(
          page: 1,
          dateFrom: '2026-10-26',
          dateTo: '2026-11-01',
          branchId: 'b1',
          staffId: null,
        ),
      ).called(1);
      await c.close();
    });
  });
}
