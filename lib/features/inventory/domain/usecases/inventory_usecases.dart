import '../../../../core/network/paginated.dart';
import '../entities/inventory_entities.dart';
import '../entities/inventory_inputs.dart';
import '../repositories/inventory_repositories.dart';

// ---- Stock
class GetStocks {
  const GetStocks(this._r);
  final StockRepository _r;
  Result<Paginated<StockItem>> call({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    String? search,
    bool lowStockOnly = false,
  }) => _r.getStocks(
    page: page,
    branchId: branchId,
    warehouseId: warehouseId,
    ingredientId: ingredientId,
    search: search,
    lowStockOnly: lowStockOnly,
  );
}

class GetStockMovements {
  const GetStockMovements(this._r);
  final StockRepository _r;
  Result<Paginated<StockMovement>> call({
    int page = 1,
    String? branchId,
    String? warehouseId,
    String? ingredientId,
    MovementType? type,
  }) => _r.getMovements(
    page: page,
    branchId: branchId,
    warehouseId: warehouseId,
    ingredientId: ingredientId,
    type: type,
  );
}

// ---- Units
class GetUnits {
  const GetUnits(this._r);
  final CatalogRepository _r;
  Result<Paginated<IngredientUnit>> call({int page = 1, String? search}) =>
      _r.getUnits(page: page, search: search);
}

class GetAllUnits {
  const GetAllUnits(this._r);
  final CatalogRepository _r;
  Result<List<IngredientUnit>> call() => _r.getAllUnits();
}

class SaveUnit {
  const SaveUnit(this._r);
  final CatalogRepository _r;
  Result<IngredientUnit> call(UnitInput input, {String? id}) =>
      id == null ? _r.createUnit(input) : _r.updateUnit(id, input);
}

class DeleteUnit {
  const DeleteUnit(this._r);
  final CatalogRepository _r;
  Result<void> call(String id) => _r.deleteUnit(id);
}

// ---- Categories
class GetCategories {
  const GetCategories(this._r);
  final CatalogRepository _r;
  Result<Paginated<IngredientCategory>> call({int page = 1, String? search}) =>
      _r.getCategories(page: page, search: search);
}

class GetAllCategories {
  const GetAllCategories(this._r);
  final CatalogRepository _r;
  Result<List<IngredientCategory>> call() => _r.getAllCategories();
}

class SaveCategory {
  const SaveCategory(this._r);
  final CatalogRepository _r;
  Result<IngredientCategory> call(CategoryInput input, {String? id}) =>
      id == null ? _r.createCategory(input) : _r.updateCategory(id, input);
}

class DeleteCategory {
  const DeleteCategory(this._r);
  final CatalogRepository _r;
  Result<void> call(String id) => _r.deleteCategory(id);
}

// ---- Ingredients
class GetIngredients {
  const GetIngredients(this._r);
  final CatalogRepository _r;
  Result<Paginated<Ingredient>> call({
    int page = 1,
    String? search,
    String? categoryId,
  }) => _r.getIngredients(page: page, search: search, categoryId: categoryId);
}

class GetAllIngredients {
  const GetAllIngredients(this._r);
  final CatalogRepository _r;
  Result<List<Ingredient>> call() => _r.getAllIngredients();
}

class SaveIngredient {
  const SaveIngredient(this._r);
  final CatalogRepository _r;
  Result<Ingredient> call(IngredientInput input, {String? id}) =>
      id == null ? _r.createIngredient(input) : _r.updateIngredient(id, input);
}

class DeleteIngredient {
  const DeleteIngredient(this._r);
  final CatalogRepository _r;
  Result<void> call(String id) => _r.deleteIngredient(id);
}

// ---- Adjustments / wastage / consumption
class GetAdjustments {
  const GetAdjustments(this._r);
  final StockOperationsRepository _r;
  Result<Paginated<StockAdjustment>> call({int page = 1, String? branchId}) =>
      _r.getAdjustments(page: page, branchId: branchId);
}

class CreateAdjustment {
  const CreateAdjustment(this._r);
  final StockOperationsRepository _r;
  Result<StockAdjustment> call(AdjustmentInput input) =>
      _r.createAdjustment(input);
}

class GetWastages {
  const GetWastages(this._r);
  final StockOperationsRepository _r;
  Result<Paginated<StockUsage>> call({int page = 1, String? branchId}) =>
      _r.getWastages(page: page, branchId: branchId);
}

class CreateWastage {
  const CreateWastage(this._r);
  final StockOperationsRepository _r;
  Result<StockUsage> call(UsageInput input) => _r.createWastage(input);
}

class GetConsumptions {
  const GetConsumptions(this._r);
  final StockOperationsRepository _r;
  Result<Paginated<StockUsage>> call({int page = 1, String? branchId}) =>
      _r.getConsumptions(page: page, branchId: branchId);
}

class CreateConsumption {
  const CreateConsumption(this._r);
  final StockOperationsRepository _r;
  Result<StockUsage> call(UsageInput input) => _r.createConsumption(input);
}

// ---- Transfers
class GetTransfers {
  const GetTransfers(this._r);
  final TransferRepository _r;
  Result<Paginated<BranchTransfer>> call({int page = 1, String? branchId}) =>
      _r.getTransfers(page: page, branchId: branchId);
}

class CreateTransfer {
  const CreateTransfer(this._r);
  final TransferRepository _r;
  Result<BranchTransfer> call(TransferInput input) => _r.createTransfer(input);
}

class CompleteTransfer {
  const CompleteTransfer(this._r);
  final TransferRepository _r;
  Result<BranchTransfer> call(String id) => _r.completeTransfer(id);
}

class DeleteTransfer {
  const DeleteTransfer(this._r);
  final TransferRepository _r;
  Result<void> call(String id) => _r.deleteTransfer(id);
}

// ---- Warehouses
class GetWarehouses {
  const GetWarehouses(this._r);
  final WarehouseRepository _r;
  Result<Paginated<Warehouse>> call({
    int page = 1,
    String? branchId,
    String? search,
  }) => _r.getWarehouses(page: page, branchId: branchId, search: search);
}

class GetAllWarehouses {
  const GetAllWarehouses(this._r);
  final WarehouseRepository _r;
  Result<List<Warehouse>> call({String? branchId}) =>
      _r.getAllWarehouses(branchId: branchId);
}

class SaveWarehouse {
  const SaveWarehouse(this._r);
  final WarehouseRepository _r;
  Result<Warehouse> call(WarehouseInput input, {String? id}) =>
      id == null ? _r.createWarehouse(input) : _r.updateWarehouse(id, input);
}

class DeleteWarehouse {
  const DeleteWarehouse(this._r);
  final WarehouseRepository _r;
  Result<void> call(String id) => _r.deleteWarehouse(id);
}
