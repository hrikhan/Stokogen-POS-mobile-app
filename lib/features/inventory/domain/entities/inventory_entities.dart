import 'package:equatable/equatable.dart';

class IngredientUnit extends Equatable {
  const IngredientUnit({
    required this.id,
    required this.name,
    required this.shortName,
    this.status = 'active',
  });
  final String id;
  final String name;
  final String shortName;
  final String status;
  @override
  List<Object?> get props => [id, name, shortName, status];
}

class IngredientCategory extends Equatable {
  const IngredientCategory({
    required this.id,
    required this.name,
    this.description = '',
    this.status = 'active',
  });
  final String id;
  final String name;
  final String description;
  final String status;
  @override
  List<Object?> get props => [id, name, description, status];
}

class Ingredient extends Equatable {
  const Ingredient({
    required this.id,
    required this.name,
    required this.sku,
    required this.categoryId,
    required this.unitId,
    required this.unitShort,
    required this.costPerUnit,
    required this.reorderLevel,
    required this.isPerishable,
    this.status = 'active',
  });
  final String id;
  final String name;
  final String sku;
  final String categoryId;
  final String unitId;
  final String unitShort;
  final String costPerUnit;
  final String reorderLevel;
  final bool isPerishable;
  final String status;
  @override
  List<Object?> get props => [
    id,
    name,
    sku,
    categoryId,
    unitId,
    unitShort,
    costPerUnit,
    reorderLevel,
    isPerishable,
    status,
  ];
}

class Warehouse extends Equatable {
  const Warehouse({
    required this.id,
    required this.name,
    required this.branchId,
    this.branchName = '',
    this.address = '',
    this.phone = '',
    this.inchargeName,
    this.isDefaultSale = false,
    this.status = 'active',
  });
  final String id;
  final String name;
  final String branchId;
  final String branchName;
  final String address;
  final String phone;
  final String? inchargeName;
  final bool isDefaultSale;
  final String status;
  @override
  List<Object?> get props => [
    id,
    name,
    branchId,
    branchName,
    address,
    phone,
    inchargeName,
    isDefaultSale,
    status,
  ];
}

class StockItem extends Equatable {
  const StockItem({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    required this.sku,
    required this.unitShort,
    required this.warehouseId,
    required this.warehouseName,
    required this.branchId,
    required this.quantity,
    required this.avgCost,
    required this.isLowStock,
    this.reorderLevel = '0',
  });
  final String id;
  final String ingredientId;
  final String ingredientName;
  final String sku;
  final String unitShort;
  final String warehouseId;
  final String warehouseName;
  final String branchId;
  final String quantity;
  final String avgCost;
  final bool isLowStock;
  final String reorderLevel;
  @override
  List<Object?> get props => [
    id,
    ingredientId,
    warehouseId,
    quantity,
    avgCost,
    isLowStock,
  ];
}

enum AdjustmentType { add, remove, set }

enum AdjustmentReason {
  countCorrection,
  openingStock,
  damaged,
  expired,
  lost,
  found,
  other,
}

class StockAdjustment extends Equatable {
  const StockAdjustment({
    required this.id,
    required this.ingredientName,
    required this.sku,
    required this.unitShort,
    required this.warehouseName,
    required this.type,
    required this.reason,
    required this.quantity,
    required this.previousQuantity,
    required this.newQuantity,
    required this.difference,
    required this.note,
    required this.createdBy,
    required this.createdAt,
  });
  final String id;
  final String ingredientName;
  final String sku;
  final String unitShort;
  final String warehouseName;
  final AdjustmentType type;
  final AdjustmentReason reason;
  final String quantity;
  final String previousQuantity;
  final String newQuantity;
  final String difference;
  final String note;
  final String createdBy;
  final DateTime? createdAt;
  @override
  List<Object?> get props => [id];
}

/// Wastage and consumption share the same shape (names resolved from lookups when the API returns ids only).
class StockUsage extends Equatable {
  const StockUsage({
    required this.id,
    required this.ingredientId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
    required this.reason,
    required this.note,
    required this.createdAt,
  });
  final String id;
  final String ingredientId;
  final String warehouseId;
  final String quantity;
  final String unitCost;
  final String reason;
  final String note;
  final DateTime? createdAt;
  @override
  List<Object?> get props => [id];
}

enum MovementType {
  purchase,
  sale,
  saleReturn,
  consumption,
  wastage,
  transferIn,
  transferOut,
  adjustmentIn,
  adjustmentOut,
  unknown;

  bool get isOut => const {
    sale,
    consumption,
    wastage,
    transferOut,
    adjustmentOut,
  }.contains(this);
}

class StockMovement extends Equatable {
  const StockMovement({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    required this.sku,
    required this.unitShort,
    required this.warehouseName,
    required this.type,
    required this.quantity,
    required this.unitCost,
    required this.value,
    required this.note,
    required this.createdBy,
    required this.createdAt,
  });
  final String id;
  final String ingredientId;
  final String ingredientName;
  final String sku;
  final String unitShort;
  final String warehouseName;
  final MovementType type;
  final String quantity;
  final String unitCost;
  final String value;
  final String note;
  final String createdBy;
  final DateTime? createdAt;
  @override
  List<Object?> get props => [id];
}

enum TransferStatus { draft, completed, other }

class TransferItem extends Equatable {
  const TransferItem({
    required this.ingredientId,
    required this.quantity,
    this.unitCost = '',
  });
  final String ingredientId;
  final String quantity;
  final String unitCost;
  @override
  List<Object?> get props => [ingredientId, quantity, unitCost];
}

class BranchTransfer extends Equatable {
  const BranchTransfer({
    required this.id,
    required this.transferNo,
    required this.fromBranchId,
    required this.fromWarehouseId,
    required this.toBranchId,
    required this.toWarehouseId,
    required this.date,
    required this.status,
    required this.notes,
    required this.items,
  });
  final String id;
  final String transferNo;
  final String fromBranchId;
  final String fromWarehouseId;
  final String toBranchId;
  final String toWarehouseId;
  final String date;
  final TransferStatus status;
  final String notes;
  final List<TransferItem> items;
  @override
  List<Object?> get props => [id, status, items];
}
