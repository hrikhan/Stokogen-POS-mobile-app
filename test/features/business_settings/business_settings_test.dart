import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/business_settings/data/models/settings_mappers.dart';
import 'package:stokogen_mobile/features/business_settings/domain/entities/business_entities.dart';
import 'package:stokogen_mobile/features/business_settings/domain/repositories/settings_repositories.dart';
import 'package:stokogen_mobile/features/business_settings/domain/usecases/settings_usecases.dart';
import 'package:stokogen_mobile/features/business_settings/presentation/cubit/branches_cubit.dart';
import 'package:stokogen_mobile/features/business_settings/presentation/cubit/resource_cubit.dart';

class _BranchRepo extends Mock implements BranchAdminRepository {}

class _FakeInput extends Fake implements BranchInput {}

const _branch = BranchDetail(
  id: 'b1',
  name: 'Main',
  status: 'active',
  vatPercent: '5.00',
  timeZone: '',
  effectiveTimeZone: 'Asia/Dhaka',
);

void main() {
  setUpAll(() => registerFallbackValue(_FakeInput()));

  group('mappers', () {
    test('business', () {
      final b = businessFrom({
        'id': '1',
        'name': 'Demo Shop',
        'contact_person': 'A',
        'address': 'X',
        'phone_number': '017',
        'email': 'a@b.com',
        'website': null,
        'logo': null,
        'time_zone': 'Asia/Dhaka',
        'currency': 'BDT',
        'currency_symbol': '৳',
      });
      expect(b.name, 'Demo Shop');
      expect(b.website, isNull);
      expect(b.currencySymbol, '৳');
    });

    test('business update json clears empty website and skips nulls', () {
      final j = businessUpdateJson(
        const BusinessUpdate(name: 'N', website: ''),
      );
      expect(j['name'], 'N');
      expect(j.containsKey('website'), isTrue);
      expect(j['website'], isNull);
      expect(j.containsKey('address'), isFalse);
    });

    test('loyalty round trip', () {
      final s = loyaltyFrom({
        'is_enabled': true,
        'earn_points': 1,
        'earn_per_amount': '100.00',
        'point_value': '1.00',
        'min_redeem_points': 0,
        'max_redeem_percent': 100,
      });
      final j = loyaltyJson(s);
      expect(j['is_enabled'], true);
      expect(j['earn_per_amount'], '100.00');
      expect(j['max_redeem_percent'], 100);
    });

    test('branch json keeps VAT only when set', () {
      expect(
        branchJson(
          const BranchInput(name: 'A'),
        ).containsKey('vat_tax_percentage'),
        isFalse,
      );
      expect(
        branchJson(
          const BranchInput(name: 'A', vatPercent: '5.00'),
        )['vat_tax_percentage'],
        '5.00',
      );
    });

    test('usage limit: unlimited vs limited', () {
      final unlimited = usageFrom({
        'code': 'x',
        'label': 'X',
        'period': 'total',
        'used': 3,
        'limit': null,
        'reached': false,
      });
      final limited = usageFrom({
        'code': 'b',
        'label': 'Branches',
        'period': 'total',
        'used': 1,
        'limit': 1,
        'reached': true,
      });
      expect(unlimited.fraction, isNull);
      expect(limited.fraction, 1.0);
      expect(limited.reached, isTrue);
    });

    test('invoice flags', () {
      final inv = invoiceFrom({
        'id': 'i',
        'number': 'INV-1',
        'kind': 'PLAN_REQUEST',
        'status': 'UNPAID',
        'total_amount': '2499.00',
        'amount_paid': '0.00',
        'balance_due': '2499.00',
        'currency_symbol': '₹',
        'is_overdue': false,
        'payments': [],
      });
      expect(inv.canCancel, isTrue);
      expect(inv.isOpenPlanRequest, isTrue);
    });
  });

  group('ResourceCubit', () {
    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'load success',
      build: () => ResourceCubit<int>(() async => const Right(1)),
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, ResourceStatus.ready);
        expect(c.state.data, 1);
      },
    );

    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'load failure -> error status',
      build: () => ResourceCubit<int>(() async => const Left(NetworkFailure())),
      act: (c) => c.load(),
      verify: (c) => expect(c.state.status, ResourceStatus.error),
    );

    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'failed save keeps data and exposes the error',
      build: () => ResourceCubit<int>(() async => const Right(1)),
      act: (c) async {
        await c.load();
        await c.save(
          () async => const Left(ValidationFailure('Name already taken')),
        );
      },
      verify: (c) {
        expect(c.state.data, 1);
        expect(c.state.error, 'Name already taken');
        expect(c.state.saving, isFalse);
      },
    );

    blocTest<ResourceCubit<int>, ResourceState<int>>(
      'successful save updates data and notice',
      build: () => ResourceCubit<int>(() async => const Right(1)),
      act: (c) async {
        await c.load();
        await c.save(() async => const Right(2), notice: 'Done');
      },
      verify: (c) {
        expect(c.state.data, 2);
        expect(c.state.notice, 'Done');
      },
    );
  });

  group('BranchesCubit', () {
    late _BranchRepo repo;
    var changed = 0;

    setUp(() {
      repo = _BranchRepo();
      changed = 0;
      when(() => repo.list()).thenAnswer((_) async => const Right([_branch]));
    });

    BranchesCubit build() => BranchesCubit(
      list: ListBranchesAdmin(repo),
      create: CreateBranch(repo),
      update: UpdateBranch(repo),
      delete: DeleteBranch(repo),
      onChanged: () => changed++,
    );

    test('load -> ready, or empty', () async {
      final c = build();
      await c.load();
      expect(c.state.status, BranchesStatus.ready);

      when(() => repo.list()).thenAnswer((_) async => const Right([]));
      final c2 = build();
      await c2.load();
      expect(c2.state.status, BranchesStatus.empty);
    });

    test(
      'create success reloads and notifies the global branch list',
      () async {
        when(
          () => repo.create(any()),
        ).thenAnswer((_) async => const Right(_branch));
        final c = build();
        final ok = await c.save(null, const BranchInput(name: 'New'));
        expect(ok, isTrue);
        expect(changed, 1);
        verify(() => repo.list()).called(1);
      },
    );

    test('plan-limit error is surfaced and nothing reloads', () async {
      when(() => repo.create(any())).thenAnswer(
        (_) async => const Left(
          ValidationFailure('Branch limit reached for the current plan.'),
        ),
      );
      final c = build();
      final ok = await c.save(null, const BranchInput(name: 'New'));
      expect(ok, isFalse);
      expect(c.state.error, contains('limit'));
      expect(changed, 0);
    });

    test('delete success', () async {
      when(() => repo.delete('b1')).thenAnswer((_) async => const Right(unit));
      final c = build();
      expect(await c.delete('b1'), isTrue);
      expect(changed, 1);
    });
  });
}
