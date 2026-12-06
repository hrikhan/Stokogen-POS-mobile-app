import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/network/paginated.dart';
import 'package:stokogen_mobile/features/purchasing/domain/entities.dart';
import 'package:stokogen_mobile/features/purchasing/domain/purchasing_repository.dart';
import 'package:stokogen_mobile/features/purchasing/domain/usecases.dart';
import 'package:stokogen_mobile/features/purchasing/presentation/bloc/base_cubits.dart';
import 'package:stokogen_mobile/features/purchasing/presentation/bloc/purchasing_cubits.dart';

class _Repo extends Mock implements PurchasingRepository {}

Supplier _s(String id) => Supplier(id: id, name: 'S$id');

PurchaseOrder _po({PoStatus status = PoStatus.draft}) => PurchaseOrder(
  id: 'po1',
  number: 'PUR-1',
  branchId: 'b',
  warehouseId: 'w',
  warehouseName: 'W',
  supplierId: 's',
  supplierName: 'S',
  purchaseDate: '2026-10-22',
  status: status,
  subtotal: '0',
  discount: '0',
  tax: '0',
  shipping: '0',
  paid: '0',
  payable: '0',
  paymentStatus: 'UNPAID',
  items: const [],
);

void main() {
  setUpAll(
    () => registerFallbackValue(
      const RecipeDraft(menuItemId: 'm', ingredientId: 'i', quantity: '1'),
    ),
  );
  late _Repo repo;
  late PurchasingUseCases uc;
  setUp(() {
    repo = _Repo();
    uc = PurchasingUseCases(repo);
  });

  group('SupplierListCubit (paged)', () {
    blocTest<SupplierListCubit, PagedState<Supplier>>(
      'load success',
      build: () {
        when(() => repo.suppliers(page: 1, search: '')).thenAnswer(
          (_) async => Right(
            Paginated(items: [_s('1')], count: 1, page: 1, hasNext: false),
          ),
        );
        return SupplierListCubit(uc);
      },
      act: (c) => c.load(),
      expect: () => [
        const PagedState<Supplier>(status: PagedStatus.loading),
        PagedState<Supplier>(status: PagedStatus.success, items: [_s('1')]),
      ],
    );

    blocTest<SupplierListCubit, PagedState<Supplier>>(
      'empty result -> empty state',
      build: () {
        when(
          () => repo.suppliers(page: 1, search: ''),
        ).thenAnswer((_) async => const Right(Paginated.empty()));
        return SupplierListCubit(uc);
      },
      act: (c) => c.load(),
      skip: 1,
      expect: () => [const PagedState<Supplier>(status: PagedStatus.empty)],
    );

    blocTest<SupplierListCubit, PagedState<Supplier>>(
      'error -> error state with message',
      build: () {
        when(
          () => repo.suppliers(page: 1, search: ''),
        ).thenAnswer((_) async => const Left(NetworkFailure()));
        return SupplierListCubit(uc);
      },
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<PagedState<Supplier>>().having(
          (s) => s.status,
          'status',
          PagedStatus.error,
        ),
      ],
    );

    blocTest<SupplierListCubit, PagedState<Supplier>>(
      'loadMore appends next page',
      build: () {
        when(() => repo.suppliers(page: 1, search: '')).thenAnswer(
          (_) async => Right(
            Paginated(items: [_s('1')], count: 2, page: 1, hasNext: true),
          ),
        );
        when(() => repo.suppliers(page: 2, search: '')).thenAnswer(
          (_) async => Right(
            Paginated(items: [_s('2')], count: 2, page: 2, hasNext: false),
          ),
        );
        return SupplierListCubit(uc);
      },
      act: (c) async {
        await c.load();
        await c.loadMore();
      },
      verify: (c) {
        expect(c.state.items.map((e) => e.id), ['1', '2']);
        expect(c.state.hasNext, isFalse);
      },
    );
  });

  group('PoDetailCubit', () {
    blocTest<PoDetailCubit, LoadState<PurchaseOrder>>(
      'setStatus updates data from API response',
      build: () {
        when(
          () => repo.purchaseOrder('po1'),
        ).thenAnswer((_) async => Right(_po()));
        when(
          () => repo.setPurchaseOrderStatus('po1', PoStatus.ordered),
        ).thenAnswer((_) async => Right(_po(status: PoStatus.ordered)));
        return PoDetailCubit(uc, 'po1');
      },
      act: (c) async {
        await c.load();
        await c.setStatus(PoStatus.ordered);
      },
      verify: (c) {
        expect(c.state.data!.status, PoStatus.ordered);
        expect(c.state.busy, isFalse);
      },
    );

    blocTest<PoDetailCubit, LoadState<PurchaseOrder>>(
      'plan-limit style validation error surfaces as actionError',
      build: () {
        when(
          () => repo.purchaseOrder('po1'),
        ).thenAnswer((_) async => Right(_po()));
        when(() => repo.deletePurchaseOrder('po1')).thenAnswer(
          (_) async => const Left(
            ValidationFailure('Only without payments or received goods.'),
          ),
        );
        return PoDetailCubit(uc, 'po1');
      },
      act: (c) async {
        await c.load();
        await c.delete();
      },
      verify: (c) {
        expect(c.state.actionError, contains('without payments'));
        expect(c.state.completed, isFalse);
      },
    );

    blocTest<PoDetailCubit, LoadState<PurchaseOrder>>(
      'delete success flags completed',
      build: () {
        when(
          () => repo.purchaseOrder('po1'),
        ).thenAnswer((_) async => Right(_po()));
        when(
          () => repo.deletePurchaseOrder('po1'),
        ).thenAnswer((_) async => const Right(unit));
        return PoDetailCubit(uc, 'po1');
      },
      act: (c) async {
        await c.load();
        await c.delete();
      },
      verify: (c) => expect(c.state.completed, isTrue),
    );
  });

  group('RecipeCubit', () {
    const line = RecipeLine(
      id: 'r1',
      menuItemId: 'm',
      ingredientId: 'i',
      ingredientName: 'Beef',
      unit: 'kg',
      quantity: '0.150',
    );

    test('add, update and remove keep list in sync', () async {
      when(
        () => repo.recipe('m'),
      ).thenAnswer((_) async => const Right(<RecipeLine>[]));
      when(
        () => repo.saveRecipeLine(any()),
      ).thenAnswer((_) async => const Right(line));
      when(
        () => repo.deleteRecipeLine('r1'),
      ).thenAnswer((_) async => const Right(unit));

      final c = RecipeCubit(uc, 'm');
      await c.load();
      await c.add(
        const RecipeDraft(
          menuItemId: 'm',
          ingredientId: 'i',
          quantity: '0.150',
        ),
      );
      expect(c.state.data, [line]);

      await c.remove('r1');
      expect(c.state.data, isEmpty);
      await c.close();
    });
  });
}
