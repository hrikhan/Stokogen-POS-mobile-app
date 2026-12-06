import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/network/paginated.dart';
import 'package:stokogen_mobile/features/customers/data/customer_remote_data_source.dart';
import 'package:stokogen_mobile/features/customers/domain/customer_entities.dart';
import 'package:stokogen_mobile/features/customers/domain/customer_repository.dart';
import 'package:stokogen_mobile/features/customers/domain/customer_usecases.dart';
import 'package:stokogen_mobile/features/customers/presentation/customer_detail_cubit.dart';
import 'package:stokogen_mobile/features/customers/presentation/customer_form_cubit.dart';
import 'package:stokogen_mobile/features/customers/presentation/customers_cubit.dart';

class _Repo extends Mock implements CustomerRepository {}

const _c = Customer(
  id: 'c1',
  fullName: 'Nadia Islam',
  branchId: 'b',
  loyaltyPoints: 10,
);
const _settings = LoyaltySettings(
  isEnabled: true,
  earnPoints: 1,
  earnPerAmount: '100.00',
  pointValue: '2.00',
  minRedeemPoints: 0,
  maxRedeemPercent: 100,
);

void main() {
  late _Repo repo;
  setUpAll(() => registerFallbackValue(const CustomerDraft(fullName: "x")));
  setUp(() => repo = _Repo());

  test('entities', () {
    expect(_c.initials, 'NI');
    expect(_settings.valueOf(10), 20.0);
    expect(LoyaltyTxType.fromApi('REDEEM_RETURN'), LoyaltyTxType.redeemReturn);
  });

  test('parses customer & transaction JSON', () {
    final c = CustomerRemoteDataSource.customer({
      'id': 'x',
      'full_name': 'A B',
      'loyalty_points': 5,
      'branch': {'id': 'br'},
      'email': 'a@b.c',
      'phone': '1',
    });
    expect((c.branchId, c.loyaltyPoints), ('br', 5));
    final t = CustomerRemoteDataSource.transaction({
      'id': 't',
      'transaction_type': 'ADJUSTMENT',
      'points': -5,
      'balance_after': 0,
      'created_at': '2026-10-21T22:46:38Z',
      'note': 'x',
    });
    expect((t.type, t.points), (LoyaltyTxType.adjustment, -5));
  });

  group('CustomersCubit', () {
    CustomersCubit build() =>
        CustomersCubit(branchId: 'b', search: SearchCustomers(repo));

    blocTest<CustomersCubit, CustomersState>(
      'load -> ready, then loadMore appends the next page',
      build: () {
        when(() => repo.getCustomers('b', search: '', page: 1)).thenAnswer(
          (_) async => const Right(
            Paginated(items: [_c], count: 2, page: 1, hasNext: true),
          ),
        );
        when(() => repo.getCustomers('b', search: '', page: 2)).thenAnswer(
          (_) async => const Right(
            Paginated(
              items: [Customer(id: 'c2', fullName: 'Rafi', branchId: 'b')],
              count: 2,
              page: 2,
              hasNext: false,
            ),
          ),
        );
        return build();
      },
      act: (c) async {
        await c.load();
        await c.loadMore();
      },
      verify: (c) {
        expect(c.state.items.map((e) => e.id), ['c1', 'c2']);
        expect(c.state.hasNext, isFalse);
      },
    );

    blocTest<CustomersCubit, CustomersState>(
      'typing debounces into a single search request',
      build: () {
        when(
          () => repo.getCustomers(
            'b',
            search: any(named: 'search'),
            page: any(named: 'page'),
          ),
        ).thenAnswer(
          (_) async => const Right(
            Paginated(items: [_c], count: 1, page: 1, hasNext: false),
          ),
        );
        return build();
      },
      act: (c) async {
        c.onQueryChanged('n');
        c.onQueryChanged('na');
        c.onQueryChanged('nad');
        await Future<void>.delayed(const Duration(milliseconds: 600));
      },
      verify: (_) {
        verify(() => repo.getCustomers('b', search: 'nad', page: 1)).called(1);
        verifyNever(() => repo.getCustomers('b', search: 'n', page: 1));
      },
    );

    blocTest<CustomersCubit, CustomersState>(
      'failure -> error state',
      build: () {
        when(
          () => repo.getCustomers('b', search: '', page: 1),
        ).thenAnswer((_) async => const Left(NetworkFailure()));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) => expect(c.state.status, CustomersStatus.error),
    );
  });

  group('CustomerDetailCubit', () {
    CustomerDetailCubit build() => CustomerDetailCubit(
      customerId: 'c1',
      getCustomer: GetCustomer(repo),
      getSettings: GetLoyaltySettings(repo),
      getTransactions: GetLoyaltyTransactions(repo),
      adjust: AdjustLoyaltyPoints(repo),
      deleteCustomer: DeleteCustomer(repo),
    );

    void stubLoad({bool settingsFail = false}) {
      when(
        () => repo.getCustomer('c1'),
      ).thenAnswer((_) async => const Right(_c));
      when(() => repo.getLoyaltySettings()).thenAnswer(
        (_) async => settingsFail
            ? const Left(ForbiddenFailure())
            : const Right(_settings),
      );
      when(
        () => repo.getLoyaltyTransactions('c1', page: any(named: 'page')),
      ).thenAnswer(
        (_) async => const Right(
          Paginated(items: [], count: 0, page: 1, hasNext: false),
        ),
      );
    }

    test('loads customer even when loyalty settings fail', () async {
      stubLoad(settingsFail: true);
      final c = build();
      await c.load();
      expect(c.state.customer, _c);
      expect(c.state.settings, isNull);
      expect(c.state.loading, isFalse);
    });

    test('adjust validates points and note, no request sent', () async {
      stubLoad();
      final c = build();
      await c.load();
      expect(await c.adjust(0, 'x'), isFalse);
      expect(await c.adjust(5, '  '), isFalse);
      verifyNever(
        () => repo.adjustLoyalty(
          any(),
          points: any(named: 'points'),
          note: any(named: 'note'),
        ),
      );
    });

    test('adjust success reloads', () async {
      stubLoad();
      when(
        () => repo.adjustLoyalty('c1', points: 50, note: 'Bonus'),
      ).thenAnswer(
        (_) async => const Right(
          LoyaltyTransaction(
            id: 't',
            type: LoyaltyTxType.adjustment,
            points: 50,
            balanceAfter: 60,
            createdAt: null,
          ),
        ),
      );
      final c = build();
      await c.load();
      expect(await c.adjust(50, ' Bonus '), isTrue);
      verify(() => repo.getCustomer('c1')).called(2);
    });

    test('adjust failure (balance below 0) keeps toast', () async {
      stubLoad();
      when(() => repo.adjustLoyalty('c1', points: -99, note: 'n')).thenAnswer(
        (_) async =>
            const Left(ValidationFailure('Balance cannot go below 0.')),
      );
      final c = build();
      await c.load();
      expect(await c.adjust(-99, 'n'), isFalse);
      expect(c.state.toast, 'Balance cannot go below 0.');
    });
  });

  group('CustomerFormCubit', () {
    blocTest<CustomerFormCubit, CustomerFormState>(
      'validates name and email',
      build: () => CustomerFormCubit(SaveCustomer(repo), 'b'),
      act: (c) async {
        await c.submit(const CustomerDraft(fullName: ' '));
        await c.submit(const CustomerDraft(fullName: 'A', email: 'bad'));
      },
      expect: () => [
        const CustomerFormState(error: 'Enter the customer name.'),
        const CustomerFormState(error: 'Enter a valid email address.'),
      ],
    );

    blocTest<CustomerFormCubit, CustomerFormState>(
      'duplicate phone error from API is shown',
      build: () {
        when(
          () => repo.saveCustomer(
            'b',
            any(),
            customerId: any(named: 'customerId'),
          ),
        ).thenAnswer(
          (_) async => const Left(
            ValidationFailure('Customer with this phone already exists.'),
          ),
        );
        return CustomerFormCubit(SaveCustomer(repo), 'b');
      },
      act: (c) => c.submit(const CustomerDraft(fullName: 'A', phone: '1')),
      expect: () => [
        const CustomerFormState(busy: true),
        const CustomerFormState(
          error: 'Customer with this phone already exists.',
        ),
      ],
    );
  });
}
