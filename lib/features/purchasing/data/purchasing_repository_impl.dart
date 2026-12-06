import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/paginated.dart';
import '../domain/entities.dart';
import '../domain/purchasing_repository.dart';
import 'models.dart';

class PurchasingRepositoryImpl implements PurchasingRepository {
  PurchasingRepositoryImpl(this._dio);
  final Dio _dio;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on DioException catch (e) {
      return Left(mapDioError(e));
    }
  }

  Future<JsonMap> _obj(Future<Response<dynamic>> call) async =>
      unwrapObject(await call);

  // ---- Suppliers
  @override
  Result<Paginated<Supplier>> suppliers({int page = 1, String? search}) =>
      _guard(
        () => getPage(
          _dio,
          '/api/suppliers/',
          page: page,
          query: {
            if (search != null && search.isNotEmpty) 'search': search,
            'ordering': 'name',
          },
          fromJson: PurchasingModels.supplier,
        ),
      );

  @override
  Result<List<Supplier>> allSuppliers() => _guard(
    () => getAll(
      _dio,
      '/api/suppliers/',
      query: {'status': 'active'},
      fromJson: PurchasingModels.supplier,
    ),
  );

  @override
  Result<Supplier> supplier(String id) => _guard(
    () async => PurchasingModels.supplier(
      await _obj(_dio.get<dynamic>('/api/suppliers/$id/')),
    ),
  );

  @override
  Result<Supplier> saveSupplier(SupplierDraft d) => _guard(() async {
    final body = PurchasingModels.supplierBody(d);
    final res = d.id == null
        ? _dio.post<dynamic>('/api/suppliers/', data: body)
        : _dio.put<dynamic>('/api/suppliers/${d.id}/', data: body);
    return PurchasingModels.supplier(await _obj(res));
  });

  @override
  Result<Unit> deleteSupplier(String id) => _guard(() async {
    await _dio.delete<dynamic>('/api/suppliers/$id/');
    return unit;
  });

  @override
  Result<SupplierStatement> statement(
    String supplierId, {
    String? from,
    String? to,
  }) => _guard(() async {
    final res = await _dio.get<dynamic>(
      '/api/suppliers/$supplierId/statement/',
      queryParameters: {'date_from': ?from, 'date_to': ?to},
    );
    return PurchasingModels.statement(unwrapObject(res));
  });

  // ---- Purchase orders
  @override
  Result<Paginated<PurchaseOrder>> purchaseOrders({
    int page = 1,
    String? branchId,
    String? supplierId,
    PoStatus? status,
  }) => _guard(
    () => getPage(
      _dio,
      '/api/purchase-orders/',
      page: page,
      query: {
        'branch_id': ?branchId,
        'supplier_id': ?supplierId,
        'status': ?status?.api,
        'ordering': '-created_at',
      },
      fromJson: PurchasingModels.purchaseOrder,
    ),
  );

  @override
  Result<PurchaseOrder> purchaseOrder(String id) => _guard(
    () async => PurchasingModels.purchaseOrder(
      await _obj(_dio.get<dynamic>('/api/purchase-orders/$id/')),
    ),
  );

  @override
  Result<PurchaseOrder> savePurchaseOrder(PoDraft d) => _guard(() async {
    final creating = d.id == null;
    final body = PurchasingModels.poBody(d, creating: creating);
    final res = creating
        ? _dio.post<dynamic>('/api/purchase-orders/', data: body)
        : _dio.patch<dynamic>('/api/purchase-orders/${d.id}/', data: body);
    return PurchasingModels.purchaseOrder(await _obj(res));
  });

  @override
  Result<PurchaseOrder> setPurchaseOrderStatus(String id, PoStatus status) =>
      _guard(
        () async => PurchasingModels.purchaseOrder(
          await _obj(
            _dio.patch<dynamic>(
              '/api/purchase-orders/$id/',
              data: {'status': status.api},
            ),
          ),
        ),
      );

  @override
  Result<Unit> deletePurchaseOrder(String id) => _guard(() async {
    await _dio.delete<dynamic>('/api/purchase-orders/$id/');
    return unit;
  });

  // ---- Goods received
  @override
  Result<Paginated<GoodsReceipt>> goodsReceived({
    int page = 1,
    String? branchId,
    String? purchaseId,
  }) => _guard(
    () => getPage(
      _dio,
      '/api/goods-received/',
      page: page,
      query: {
        'branch_id': ?branchId,
        'purchase_ref_id': ?purchaseId,
        'ordering': '-created_at',
      },
      fromJson: PurchasingModels.receipt,
    ),
  );

  @override
  Result<GoodsReceipt> goodsReceipt(String id) => _guard(
    () async => PurchasingModels.receipt(
      await _obj(_dio.get<dynamic>('/api/goods-received/$id/')),
    ),
  );

  @override
  Result<GoodsReceipt> receiveGoods(ReceiveDraft d) => _guard(
    () async => PurchasingModels.receipt(
      await _obj(
        _dio.post<dynamic>(
          '/api/goods-received/',
          data: PurchasingModels.receiveBody(d),
        ),
      ),
    ),
  );

  // ---- Payments
  @override
  Result<Paginated<SupplierPayment>> payments({
    int page = 1,
    String? supplierId,
    String? purchaseOrderId,
    String? status,
  }) => _guard(
    () => getPage(
      _dio,
      '/api/supplier-payments/',
      page: page,
      query: {
        'supplier_id': ?supplierId,
        'purchase_order_id': ?purchaseOrderId,
        'status': ?status,
        'ordering': '-created_at',
      },
      fromJson: PurchasingModels.payment,
    ),
  );

  @override
  Result<SupplierPayment> createPayment(PaymentDraft d) => _guard(
    () async => PurchasingModels.payment(
      await _obj(
        _dio.post<dynamic>(
          '/api/supplier-payments/',
          data: PurchasingModels.paymentBody(d),
        ),
      ),
    ),
  );

  @override
  Result<SupplierPayment> voidPayment(String id, String reason) => _guard(
    () async => PurchasingModels.payment(
      await _obj(
        _dio.post<dynamic>(
          '/api/supplier-payments/$id/void/',
          data: {'reason': reason},
        ),
      ),
    ),
  );

  // ---- Recipes
  @override
  Result<List<RecipeLine>> recipe(String menuItemId) => _guard(
    () => getAll(
      _dio,
      '/api/recipe-ingredients/',
      query: {'menu_item_id': menuItemId},
      fromJson: PurchasingModels.recipeLine,
    ),
  );

  @override
  Result<RecipeLine> saveRecipeLine(RecipeDraft d) => _guard(() async {
    final body = PurchasingModels.recipeBody(d);
    final res = d.id == null
        ? _dio.post<dynamic>('/api/recipe-ingredients/', data: body)
        : _dio.patch<dynamic>('/api/recipe-ingredients/${d.id}/', data: body);
    return PurchasingModels.recipeLine(await _obj(res));
  });

  @override
  Result<Unit> deleteRecipeLine(String id) => _guard(() async {
    await _dio.delete<dynamic>('/api/recipe-ingredients/$id/');
    return unit;
  });

  // ---- Lookups
  @override
  Result<List<IngredientRef>> ingredients() => _guard(
    () => getAll(
      _dio,
      '/api/ingredients/',
      query: {'status': 'active', 'ordering': 'name'},
      fromJson: PurchasingModels.ingredient,
    ),
  );

  @override
  Result<List<WarehouseRef>> warehouses(String branchId) => _guard(
    () => getAll(
      _dio,
      '/api/warehouses/',
      query: {'branch_id': branchId, 'status': 'active'},
      fromJson: PurchasingModels.warehouse,
    ),
  );

  @override
  Result<Paginated<MenuItemRef>> menuItems({
    int page = 1,
    String? branchId,
    String? search,
  }) => _guard(
    () => getPage(
      _dio,
      '/api/menu-items/',
      page: page,
      pageSize: 30,
      query: {
        'branch_id': ?branchId,
        if (search != null && search.isNotEmpty) 'search': search,
      },
      fromJson: PurchasingModels.menuItem,
    ),
  );
}
