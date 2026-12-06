import 'inventory_entities.dart';

/// Write-side payloads (domain inputs). Serialized in the data layer.
class UnitInput {
  const UnitInput({required this.name, required this.shortName});
  final String name;
  final String shortName;
}

class CategoryInput {
  const CategoryInput({required this.name, this.description = ''});
  final String name;
  final String description;
}

class IngredientInput {
  const IngredientInput({
    required this.name,
    required this.sku,
    required this.categoryId,
    required this.unitId,
    required this.costPerUnit,
    required this.reorderLevel,
    required this.isPerishable,
  });
  final String name;
  final String sku;
  final String categoryId;
  final String unitId;
  final String costPerUnit;
  final String reorderLevel;
  final bool isPerishable;
}

class AdjustmentInput {
  const AdjustmentInput({
    required this.branchId,
    required this.warehouseId,
    required this.ingredientId,
    required this.type,
    required this.quantity,
    required this.reason,
    this.unitCost,
    this.note = '',
  });
  final String branchId;
  final String warehouseId;
  final String ingredientId;
  final AdjustmentType type;
  final String quantity;
  final AdjustmentReason reason;
  final String? unitCost;
  final String note;
}

/// Used for both consumption (no reason) and wastage (free-text reason).
class UsageInput {
  const UsageInput({
    required this.branchId,
    required this.warehouseId,
    required this.ingredientId,
    required this.quantity,
    this.reason = '',
    this.note = '',
  });
  final String branchId;
  final String warehouseId;
  final String ingredientId;
  final String quantity;
  final String reason;
  final String note;
}

class TransferInput {
  const TransferInput({
    required this.fromBranchId,
    required this.fromWarehouseId,
    required this.toBranchId,
    required this.toWarehouseId,
    required this.date,
    required this.complete,
    required this.items,
    this.notes = '',
  });
  final String fromBranchId;
  final String fromWarehouseId;
  final String toBranchId;
  final String toWarehouseId;
  final String date;
  final bool complete;
  final List<TransferItem> items;
  final String notes;
}

class WarehouseInput {
  const WarehouseInput({
    required this.name,
    required this.branchId,
    this.address = '',
    this.phone = '',
    this.isDefaultSale = false,
    this.active = true,
  });
  final String name;
  final String branchId;
  final String address;
  final String phone;
  final bool isDefaultSale;
  final bool active;
}
