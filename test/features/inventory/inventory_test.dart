import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart' hide isEmpty;
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/network/paginated.dart';
import 'package:stokogen_mobile/features/auth/domain/entities/user.dart';
import 'package:stokogen_mobile/features/inventory/data/datasources/inventory_remote_data_source.dart';
import 'package:stokogen_mobile/features/inventory/data/models/inventory_mappers.dart';
import 'package:stokogen_mobile/features/inventory/data/repositories/inventory_repositories_impl.dart';
import 'package:stokogen_mobile/features/inventory/domain/entities/inventory_entities.dart';
import 'package:stokogen_mobile/features/inventory/domain/entities/inventory_inputs.dart';
import 'package:stokogen_mobile/features/inventory/presentation/bloc/paged_cubit.dart';
import 'package:stokogen_mobile/features/inventory/presentation/widgets/inventory_access.dart';
import 'package:stokogen_mobile/features/inventory/presentation/widgets/inventory_format.dart';

class _MockRemote extends Mock implements InventoryRemoteDataSource {}

User _user(UserRole r, {bool readOnly = false}) => User(
  id: '1',
  email: 'x@y.z',
  role: r,
  mustChangePassword: false,
  subscription: readOnly
      ? const Subscription(
          status: SubscriptionStatus.expired,
          planName: 'Starter',
          readOnly: true,
        )
      : null,
);

void main() {
  group('mappers', () {
    test('stock row: nested ingredient + unit object', () {
      final s = stockFromJson({
        'id': 's1',
        'branch': {'id': 'b1'},
        'warehouse': {'id': 'w1', 'name': 'Main'},
        'ingredient': {
          'id': 'i1',
          'name': 'Beef',
          'sku': 'ING-BEEF',
          'reorder_level': '2.000',
          'unit': {'short_name': 'kg'},
        },
        'quantity': '10.000',
        'avg_cost': '800.00',
        'is_low_stock': true,
      });
      expect(s.ingredientName, 'Beef');
      expect(s.unitShort, 'kg');
      expect(s.warehouseName, 'Main');
      expect(s.isLowStock, isTrue);
      expect(s.reorderLevel, '2.000');
    });

    test('movement: unit as plain string and type mapping', () {
      final m = movementFromJson({
        'id': 'm1',
        'ingredient': {'id': 'i1', 'name': 'Beef', 'sku': 'S', 'unit': 'kg'},
        'warehouse': {'name': 'Main'},
        'movement_type': 'TRANSFER_OUT',
        'quantity': '-1.500',
        'unit_cost': '800.00',
        'value': '-1200.00',
      });
      expect(m.unitShort, 'kg');
      expect(m.type, MovementType.transferOut);
      expect(m.type.isOut, isTrue);
    });

    test('transfer parses status and items', () {
      final t = transferFromJson({
        'id': 't1',
        'transfer_no': 'TRF-1',
        'status': 'DRAFT',
        'transfer_date': '2026-10-22',
        'items': [
          {'ingredient_id': 'i1', 'quantity': '1.000', 'unit_cost': '800.00'},
        ],
      });
      expect(t.status, TransferStatus.draft);
      expect(t.items.single.quantity, '1.000');
    });

    test('request bodies keep money/quantities as strings', () {
      final adj = adjustmentBody(
        const AdjustmentInput(
          branchId: 'b',
          warehouseId: 'w',
          ingredientId: 'i',
          type: AdjustmentType.remove,
          quantity: '75.000',
          reason: AdjustmentReason.damaged,
        ),
      );
      expect(adj['adjustment_type'], 'REMOVE');
      expect(adj['reason'], 'DAMAGED');
      expect(adj['quantity'], '75.000');
      expect(adj.containsKey('note'), isFalse);

      final tr = transferBody(
        const TransferInput(
          fromBranchId: 'a',
          fromWarehouseId: 'b',
          toBranchId: 'c',
          toWarehouseId: 'd',
          date: '2026-10-22',
          complete: false,
          items: [TransferItem(ingredientId: 'i', quantity: '1.5')],
        ),
      );
      expect(tr['status'], 'DRAFT');
      expect((tr['items'] as List).single, {
        'ingredient_id': 'i',
        'quantity': '1.5',
      });
    });
  });

  group('formatting + validation', () {
    test('fmtQty trims zeros', () {
      expect(fmtQty('10.000'), '10');
      expect(fmtQty('1.500'), '1.5');
      expect(fmtQty('0.125'), '0.125');
    });
    test('isValidDecimal', () {
      expect(isValidDecimal('0'), isFalse);
      expect(isValidDecimal('0', allowZero: true), isTrue);
      expect(isValidDecimal('1.5'), isTrue);
      expect(isValidDecimal('abc'), isFalse);
      expect(isValidDecimal(''), isFalse);
    });
  });

  group('InventoryAccess', () {
    test('warehouse incharge cannot manage catalog but can operate', () {
      final a = InventoryAccess(_user(UserRole.warehouseIncharge));
      expect(a.canView, isTrue);
      expect(a.canManageCatalog, isFalse);
      expect(a.canOperate, isTrue);
      expect(a.canManageWarehouses, isFalse);
    });
    test('manager can manage warehouses; read-only blocks writes', () {
      expect(
        InventoryAccess(_user(UserRole.manager)).canManageWarehouses,
        isTrue,
      );
      final ro = InventoryAccess(_user(UserRole.manager, readOnly: true));
      expect(ro.canOperate, isFalse);
      expect(ro.canManageCatalog, isFalse);
    });
    test(
      'cashier has no inventory access',
      () => expect(InventoryAccess(_user(UserRole.cashier)).canView, isFalse),
    );
  });

  group('StockRepositoryImpl', () {
    late _MockRemote remote;
    setUp(() => remote = _MockRemote());

    test('maps DioException to Failure', () async {
      when(
        () => remote.stocks(
          page: any(named: 'page'),
          branchId: any(named: 'branchId'),
          warehouseId: any(named: 'warehouseId'),
          ingredientId: any(named: 'ingredientId'),
          search: any(named: 'search'),
          lowStockOnly: any(named: 'lowStockOnly'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
        ),
      );
      final r = await StockRepositoryImpl(remote).getStocks();
      expect(r, const Left<Failure, Paginated<StockItem>>(NetworkFailure()));
    });
  });

  group('PagedCubit', () {
    Paginated<int> page(List<int> i, {bool next = false}) =>
        Paginated(items: i, count: i.length, page: 1, hasNext: next);

    blocTest<PagedCubit<int>, PagedState<int>>(
      'load success then empty state',
      build: () => PagedCubit<int>((p, q) async => Right(page(const []))),
      act: (c) => c.load(),
      expect: () => [
        isA<PagedState<int>>().having(
          (s) => s.status,
          'status',
          PagedStatus.loading,
        ),
        isA<PagedState<int>>().having(
          (s) => s.status,
          'status',
          PagedStatus.empty,
        ),
      ],
    );

    blocTest<PagedCubit<int>, PagedState<int>>(
      'load error surfaces message',
      build: () => PagedCubit<int>((p, q) async => const Left(ServerFailure())),
      act: (c) => c.load(),
      skip: 1,
      expect: () => [
        isA<PagedState<int>>()
            .having((s) => s.status, 'status', PagedStatus.error)
            .having((s) => s.error, 'error', isNotNull),
      ],
    );

    test('loadMore appends next page, stops when no next', () async {
      final calls = <int>[];
      final c = PagedCubit<int>((p, q) async {
        calls.add(p);
        return Right(
          p == 1
              ? page([1, 2], next: true)
              : Paginated(items: const [3], count: 3, page: 2, hasNext: false),
        );
      });
      await c.load();
      await c.loadMore();
      expect(c.state.items, [1, 2, 3]);
      expect(c.state.hasNext, isFalse);
      await c.loadMore(); // no-op
      expect(calls, [1, 2]);
      await c.close();
    });

    test('search reloads with the query', () async {
      final queries = <String?>[];
      final c = PagedCubit<int>((p, q) async {
        queries.add(q);
        return Right(page([1]));
      });
      await c.search('beef');
      expect(queries.last, 'beef');
      expect(c.state.search, 'beef');
      await c.search('');
      expect(c.state.search, isNull);
      await c.close();
    });
  });
}
