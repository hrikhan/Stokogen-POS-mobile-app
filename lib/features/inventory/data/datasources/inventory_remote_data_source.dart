import 'package:dio/dio.dart';

import '../../../../core/network/paginated.dart';
import '../../domain/entities/inventory_entities.dart';
import '../../domain/entities/inventory_inputs.dart';
import '../models/inventory_mappers.dart';

/// All inventory endpoints. Throws [DioException]; repositories map to Failures.
class InventoryRemoteDataSource {
  const InventoryRemoteDataSource(this._dio);
  final Dio _dio;

  Map<String, dynamic> _q(Map<String, Object?> m) => {
    for (final e in m.entries)
      if (e.value != null && '${e.value}'.isNotEmpty) e.key: e.value,
  };

  Future<T> _write<T>(
    String method,
    String path,
    JsonMap body,
    T Function(JsonMap) map,
  ) async {
    final res = await _dio.request<dynamic>(
      path,
      data: body,
      options: Options(method: method),
    );
    return map(unwrapObject(res));
  }

  Future<void> _delete(String path) async {
    await _dio.delete<dynamic>(path);
  }

  // ---- stock
  Future<Paginated<StockItem>> stocks({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    String? search,
    bool lowStockOnly = false,
  }) => getPage(
    _dio,
    lowStockOnly
        ? '/api/ingredient-stocks/low-stock/'
        : '/api/ingredient-stocks/',
    page: page,
    query: _q({
      'branch_id': branchId,
      'warehouse_id': warehouseId,
      'ingredient_id': ingredientId,
      'search': search,
    }),
    fromJson: stockFromJson,
  );

  Future<Paginated<StockMovement>> movements({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    MovementType? type,
  }) => getPage(
    _dio,
    '/api/stock-movements/',
    page: page,
    query: _q({
      'branch_id': branchId,
      'warehouse_id': warehouseId,
      'ingredient_id': ingredientId,
      'movement_type': type == null ? null : movementToApi(type),
    }),
    fromJson: movementFromJson,
  );

  // ---- units
  Future<Paginated<IngredientUnit>> units(int page, String? search) => getPage(
    _dio,
    '/api/ingredient-units/',
    page: page,
    query: _q({'search': search}),
    fromJson: unitFromJson,
  );
  Future<List<IngredientUnit>> allUnits() =>
      getAll(_dio, '/api/ingredient-units/', fromJson: unitFromJson);
  Future<IngredientUnit> createUnit(UnitInput i) =>
      _write('POST', '/api/ingredient-units/', unitBody(i), unitFromJson);
  Future<IngredientUnit> updateUnit(String id, UnitInput i) =>
      _write('PATCH', '/api/ingredient-units/$id/', unitBody(i), unitFromJson);
  Future<void> deleteUnit(String id) => _delete('/api/ingredient-units/$id/');

  // ---- categories
  Future<Paginated<IngredientCategory>> categories(int page, String? search) =>
      getPage(
        _dio,
        '/api/ingredient-categories/',
        page: page,
        query: _q({'search': search}),
        fromJson: categoryFromJson,
      );
  Future<List<IngredientCategory>> allCategories() =>
      getAll(_dio, '/api/ingredient-categories/', fromJson: categoryFromJson);
  Future<IngredientCategory> createCategory(CategoryInput i) => _write(
    'POST',
    '/api/ingredient-categories/',
    categoryBody(i),
    categoryFromJson,
  );
  Future<IngredientCategory> updateCategory(String id, CategoryInput i) =>
      _write(
        'PATCH',
        '/api/ingredient-categories/$id/',
        categoryBody(i),
        categoryFromJson,
      );
  Future<void> deleteCategory(String id) =>
      _delete('/api/ingredient-categories/$id/');

  // ---- ingredients
  Future<Paginated<Ingredient>> ingredients(
    int page,
    String? search,
    String? categoryId,
  ) => getPage(
    _dio,
    '/api/ingredients/',
    page: page,
    query: _q({'search': search, 'category_id': categoryId}),
    fromJson: ingredientFromJson,
  );
  Future<List<Ingredient>> allIngredients() =>
      getAll(_dio, '/api/ingredients/', fromJson: ingredientFromJson);
  Future<Ingredient> createIngredient(IngredientInput i) => _write(
    'POST',
    '/api/ingredients/',
    ingredientBody(i),
    ingredientFromJson,
  );
  Future<Ingredient> updateIngredient(String id, IngredientInput i) => _write(
    'PATCH',
    '/api/ingredients/$id/',
    ingredientBody(i),
    ingredientFromJson,
  );
  Future<void> deleteIngredient(String id) => _delete('/api/ingredients/$id/');

  // ---- adjustments / wastage / consumption
  Future<Paginated<StockAdjustment>> adjustments(int page, String? branchId) =>
      getPage(
        _dio,
        '/api/stock-adjustments/',
        page: page,
        query: _q({'branch_id': branchId}),
        fromJson: adjustmentFromJson,
      );
  Future<StockAdjustment> createAdjustment(AdjustmentInput i) => _write(
    'POST',
    '/api/stock-adjustments/',
    adjustmentBody(i),
    adjustmentFromJson,
  );

  Future<Paginated<StockUsage>> wastages(int page, String? branchId) => getPage(
    _dio,
    '/api/kitchen-wastages/',
    page: page,
    query: _q({'branch_id': branchId}),
    fromJson: usageFromJson,
  );
  Future<StockUsage> createWastage(UsageInput i) => _write(
    'POST',
    '/api/kitchen-wastages/',
    usageBody(i, withReason: true),
    usageFromJson,
  );

  Future<Paginated<StockUsage>> consumptions(int page, String? branchId) =>
      getPage(
        _dio,
        '/api/inventory-consumptions/',
        page: page,
        query: _q({'branch_id': branchId}),
        fromJson: usageFromJson,
      );
  Future<StockUsage> createConsumption(UsageInput i) => _write(
    'POST',
    '/api/inventory-consumptions/',
    usageBody(i, withReason: false),
    usageFromJson,
  );

  // ---- transfers
  Future<Paginated<BranchTransfer>> transfers(int page, String? branchId) =>
      getPage(
        _dio,
        '/api/branch-transfers/',
        page: page,
        query: _q({'branch_id': branchId}),
        fromJson: transferFromJson,
      );
  Future<BranchTransfer> createTransfer(TransferInput i) => _write(
    'POST',
    '/api/branch-transfers/',
    transferBody(i),
    transferFromJson,
  );
  Future<BranchTransfer> completeTransfer(String id) => _write(
    'PATCH',
    '/api/branch-transfers/$id/',
    {'status': 'COMPLETED'},
    transferFromJson,
  );
  Future<void> deleteTransfer(String id) =>
      _delete('/api/branch-transfers/$id/');

  // ---- warehouses
  Future<Paginated<Warehouse>> warehouses(
    int page,
    String? branchId,
    String? search,
  ) => getPage(
    _dio,
    '/api/warehouses/',
    page: page,
    query: _q({'branch_id': branchId, 'search': search}),
    fromJson: warehouseFromJson,
  );
  Future<List<Warehouse>> allWarehouses(String? branchId) => getAll(
    _dio,
    '/api/warehouses/',
    query: _q({'branch_id': branchId}),
    fromJson: warehouseFromJson,
  );
  Future<Warehouse> createWarehouse(WarehouseInput i) =>
      _write('POST', '/api/warehouses/', warehouseBody(i), warehouseFromJson);
  Future<Warehouse> updateWarehouse(String id, WarehouseInput i) => _write(
    'PATCH',
    '/api/warehouses/$id/',
    warehouseBody(i),
    warehouseFromJson,
  );
  Future<void> deleteWarehouse(String id) => _delete('/api/warehouses/$id/');
}
