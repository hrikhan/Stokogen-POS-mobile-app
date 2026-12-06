import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/attendance/data/models/attendance_models.dart';
import 'package:stokogen_mobile/features/attendance/domain/entities/attendance_entities.dart';
import 'package:stokogen_mobile/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:stokogen_mobile/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:stokogen_mobile/features/attendance/presentation/cubit/attendance_cubits.dart';

class _Repo extends Mock implements AttendanceRepository {}

final _rec = AttendanceRecord(
  id: 'a1',
  clockIn: DateTime(2026),
  workedMinutes: 0,
  lateMinutes: 10,
  leftEarlyMinutes: 0,
  isOpen: true,
  source: 'SELF',
);

void main() {
  test('mapper parses current attendance with shift', () {
    final c = AttendanceMapper.current({
      'on_duty': true,
      'attendance': {
        'id': 'a1',
        'clock_in': '2026-10-21T22:46:37Z',
        'clock_out': null,
        'worked_minutes': 0,
        'late_minutes': 10,
        'left_early_minutes': 0,
        'is_open': true,
        'source': 'SELF',
      },
      'shift': {
        'id': 's1',
        'date': '2026-10-22',
        'start_time': '04:36:00',
        'end_time': '12:36:00',
        'break_minutes': 30,
        'scheduled_minutes': 450,
      },
    });
    expect(c.onDuty, isTrue);
    expect(c.attendance!.lateMinutes, 10);
    expect(c.shift!.scheduledMinutes, 450);
  });

  test('mapper handles off-duty with no shift', () {
    final c = AttendanceMapper.current({
      'on_duty': false,
      'attendance': null,
      'shift': null,
    });
    expect(c.onDuty, isFalse);
    expect(c.shift, isNull);
  });

  group('MyShiftCubit', () {
    late _Repo repo;
    MyShiftCubit build() => MyShiftCubit(
      GetCurrentAttendanceUseCase(repo),
      ClockInUseCase(repo),
      ClockOutUseCase(repo),
    );
    setUp(() => repo = _Repo());

    blocTest<MyShiftCubit, MyShiftState>(
      'clock in success shows message then reloads',
      build: () {
        when(
          () => repo.clockIn(note: 'late bus'),
        ).thenAnswer((_) async => Right(_rec));
        when(() => repo.getCurrent()).thenAnswer(
          (_) async => Right(CurrentAttendance(onDuty: true, attendance: _rec)),
        );
        return build();
      },
      act: (c) => c.clockIn(note: 'late bus'),
      verify: (c) {
        expect(c.state.current!.onDuty, isTrue);
        expect(c.state.message, 'Clocked in');
        expect(c.state.updating, isFalse);
      },
    );

    blocTest<MyShiftCubit, MyShiftState>(
      'clock in failure keeps state and reports error',
      build: () {
        when(() => repo.clockIn(note: null)).thenAnswer(
          (_) async => const Left(
            ValidationFailure('You are already clocked in. Clock out first.'),
          ),
        );
        return build();
      },
      act: (c) => c.clockIn(),
      verify: (c) {
        expect(c.state.messageIsError, isTrue);
        expect(c.state.message, contains('already clocked in'));
      },
    );

    blocTest<MyShiftCubit, MyShiftState>(
      'load error',
      build: () {
        when(() => repo.getCurrent()).thenAnswer(
          (_) async => const Left(ForbiddenFailure('no staff profile')),
        );
        return build();
      },
      act: (c) => c.load(),
      verify: (c) => expect(c.state.status, MyShiftStatus.error),
    );
  });
}
