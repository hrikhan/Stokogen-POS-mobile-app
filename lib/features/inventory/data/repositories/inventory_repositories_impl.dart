import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/inventory_entities.dart';
import '../../domain/entities/inventory_inputs.dart';
import '../../domain/repositories/inventory_repositories.dart';
import '../datasources/inventory_remote_data_source.dart';

Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
  try {
    return Right(await run());
  } on DioException catch (e) {
    return Left(mapDioError(e));
  } catch (_) {
    return const Left(UnknownFailure());
  }
}

class StockRepositoryImpl implements StockRepository {
  const StockRepositoryImpl(this._d);
  final InventoryRemoteDataSource _d;

  @override
  Result<Paginated<StockItem>> getStocks({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    String? search,
    bool lowStockOnly = false,
  }) => _guard(
    () => _d.stocks(
      page: page,
      branchId: branchId,
      warehouseId: warehouseId,
      ingredientId: ingredientId,
      search: search,
      lowStockOnly: lowStockOnly,
    ),
  );

  @override
  Result<Paginated<StockMovement>> getMovements({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    MovementType? type,
  }) => _guard(
    () => _d.movements(
      page: page,
      branchId: branchId,
      warehouseId: warehouseId,
      ingredientId: ingredientId,
      type: type,
    ),
  );
}

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this._d);
  final InventoryRemoteDataSource _d;

  @override
  Result<Paginated<IngredientUnit>> getUnits({int page = 1, String? search}) =>
      _guard(() => _d.units(page, search));
  @override
  Result<List<IngredientUnit>> getAllUnits() => _guard(_d.allUnits);
  @override
  Result<IngredientUnit> createUnit(UnitInput input) =>
      _guard(() => _d.createUnit(input));
  @override
  Result<IngredientUnit> updateUnit(String id, UnitInput input) =>
      _guard(() => _d.updateUnit(id, input));
  @override
  Result<void> deleteUnit(String id) => _guard(() => _d.deleteUnit(id));

  @override
  Result<Paginated<IngredientCategory>> getCategories({
    int page = 1,
    String? search,
  }) => _guard(() => _d.categories(page, search));
  @override
  Result<List<IngredientCategory>> getAllCategories() =>
      _guard(_d.allCategories);
  @override
  Result<IngredientCategory> createCategory(CategoryInput input) =>
      _guard(() => _d.createCategory(input));
  @override
  Result<IngredientCategory> updateCategory(String id, CategoryInput input) =>
      _guard(() => _d.updateCategory(id, input));
  @override
  Result<void> deleteCategory(String id) => _guard(() => _d.deleteCategory(id));

  @override
  Result<Paginated<Ingredient>> getIngredients({
    int page = 1,
    String? search,
    String? categoryId,
  }) => _guard(() => _d.ingredients(page, search, categoryId));
  @override
  Result<List<Ingredient>> getAllIngredients() => _guard(_d.allIngredients);
  @override
  Result<Ingredient> createIngredient(IngredientInput input) =>
      _guard(() => _d.createIngredient(input));
  @override
  Result<Ingredient> updateIngredient(String id, IngredientInput input) =>
      _guard(() => _d.updateIngredient(id, input));
  @override
  Result<void> deleteIngredient(String id) =>
      _guard(() => _d.deleteIngredient(id));
}

class StockOperationsRepositoryImpl implements StockOperationsRepository {
  const StockOperationsRepositoryImpl(this._d);
  final InventoryRemoteDataSource _d;

  @override
  Result<Paginated<StockAdjustment>> getAdjustments({
    int page = 1,
    String? branchId,
  }) => _guard(() => _d.adjustments(page, branchId));
  @override
  Result<StockAdjustment> createAdjustment(AdjustmentInput input) =>
      _guard(() => _d.createAdjustment(input));
  @override
  Result<Paginated<StockUsage>> getWastages({int page = 1, String? branchId}) =>
      _guard(() => _d.wastages(page, branchId));
  @override
  Result<StockUsage> createWastage(UsageInput input) =>
      _guard(() => _d.createWastage(input));
  @override
  Result<Paginated<StockUsage>> getConsumptions({
    int page = 1,
    String? branchId,
  }) => _guard(() => _d.consumptions(page, branchId));
  @override
  Result<StockUsage> createConsumption(UsageInput input) =>
      _guard(() => _d.createConsumption(input));
}

class TransferRepositoryImpl implements TransferRepository {
  const TransferRepositoryImpl(this._d);
  final InventoryRemoteDataSource _d;

  @override
  Result<Paginated<BranchTransfer>> getTransfers({
    int page = 1,
    String? branchId,
  }) => _guard(() => _d.transfers(page, branchId));
  @override
  Result<BranchTransfer> createTransfer(TransferInput input) =>
      _guard(() => _d.createTransfer(input));
  @override
  Result<BranchTransfer> completeTransfer(String id) =>
      _guard(() => _d.completeTransfer(id));
  @override
  Result<void> deleteTransfer(String id) => _guard(() => _d.deleteTransfer(id));
}

class WarehouseRepositoryImpl implements WarehouseRepository {
  const WarehouseRepositoryImpl(this._d);
  final InventoryRemoteDataSource _d;

  @override
  Result<Paginated<Warehouse>> getWarehouses({
    int page = 1,
    String? branchId,
    String? search,
  }) => _guard(() => _d.warehouses(page, branchId, search));
  @override
  Result<List<Warehouse>> getAllWarehouses({String? branchId}) =>
      _guard(() => _d.allWarehouses(branchId));
  @override
  Result<Warehouse> createWarehouse(WarehouseInput input) =>
      _guard(() => _d.createWarehouse(input));
  @override
  Result<Warehouse> updateWarehouse(String id, WarehouseInput input) =>
      _guard(() => _d.updateWarehouse(id, input));
  @override
  Result<void> deleteWarehouse(String id) =>
      _guard(() => _d.deleteWarehouse(id));
}
