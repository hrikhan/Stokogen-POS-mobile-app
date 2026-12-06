import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/inventory_entities.dart';
import '../entities/inventory_inputs.dart';

typedef Result<T> = Future<Either<Failure, T>>;

abstract interface class StockRepository {
  Result<Paginated<StockItem>> getStocks({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    String? search,
    bool lowStockOnly = false,
  });
  Result<Paginated<StockMovement>> getMovements({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    MovementType? type,
  });
}

abstract interface class CatalogRepository {
  Result<Paginated<IngredientUnit>> getUnits({int page = 1, String? search});
  Result<List<IngredientUnit>> getAllUnits();
  Result<IngredientUnit> createUnit(UnitInput input);
  Result<IngredientUnit> updateUnit(String id, UnitInput input);
  Result<void> deleteUnit(String id);

  Result<Paginated<IngredientCategory>> getCategories({
    int page = 1,
    String? search,
  });
  Result<List<IngredientCategory>> getAllCategories();
  Result<IngredientCategory> createCategory(CategoryInput input);
  Result<IngredientCategory> updateCategory(String id, CategoryInput input);
  Result<void> deleteCategory(String id);

  Result<Paginated<Ingredient>> getIngredients({
    int page = 1,
    String? search,
    String? categoryId,
  });
  Result<List<Ingredient>> getAllIngredients();
  Result<Ingredient> createIngredient(IngredientInput input);
  Result<Ingredient> updateIngredient(String id, IngredientInput input);
  Result<void> deleteIngredient(String id);
}

abstract interface class StockOperationsRepository {
  Result<Paginated<StockAdjustment>> getAdjustments({
    int page = 1,
    String? branchId,
  });
  Result<StockAdjustment> createAdjustment(AdjustmentInput input);
  Result<Paginated<StockUsage>> getWastages({int page = 1, String? branchId});
  Result<StockUsage> createWastage(UsageInput input);
  Result<Paginated<StockUsage>> getConsumptions({
    int page = 1,
    String? branchId,
  });
  Result<StockUsage> createConsumption(UsageInput input);
}

abstract interface class TransferRepository {
  Result<Paginated<BranchTransfer>> getTransfers({
    int page = 1,
    String? branchId,
  });
  Result<BranchTransfer> createTransfer(TransferInput input);
  Result<BranchTransfer> completeTransfer(String id);
  Result<void> deleteTransfer(String id);
}

abstract interface class WarehouseRepository {
  Result<Paginated<Warehouse>> getWarehouses({
    int page = 1,
    String? branchId,
    String? search,
  });
  Result<List<Warehouse>> getAllWarehouses({String? branchId});
  Result<Warehouse> createWarehouse(WarehouseInput input);
  Result<Warehouse> updateWarehouse(String id, WarehouseInput input);
  Result<void> deleteWarehouse(String id);
}
