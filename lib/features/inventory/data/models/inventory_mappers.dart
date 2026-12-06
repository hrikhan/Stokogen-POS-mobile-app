import '../../../../core/network/paginated.dart';
import '../../domain/entities/inventory_entities.dart';
import '../../domain/entities/inventory_inputs.dart';

String _s(Object? v, [String d = '']) => v == null ? d : '$v';
Map<String, dynamic> _m(Object? v) => v is Map<String, dynamic> ? v : const {};
DateTime? _dt(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// `unit` can be an object ({short_name}) or a plain string ("kg").
String _unitShort(Object? u) => u is Map ? _s(u['short_name']) : _s(u);

IngredientUnit unitFromJson(JsonMap j) => IngredientUnit(
  id: _s(j['id']),
  name: _s(j['name']),
  shortName: _s(j['short_name']),
  status: _s(j['status'], 'active'),
);

IngredientCategory categoryFromJson(JsonMap j) => IngredientCategory(
  id: _s(j['id']),
  name: _s(j['name']),
  description: _s(j['description']),
  status: _s(j['status'], 'active'),
);

Ingredient ingredientFromJson(JsonMap j) => Ingredient(
  id: _s(j['id']),
  name: _s(j['name']),
  sku: _s(j['sku']),
  categoryId: _s(j['category_id']),
  unitId: _s(j['unit_id'] ?? _m(j['unit'])['id']),
  unitShort: _unitShort(j['unit']),
  costPerUnit: _s(j['cost_per_unit'], '0.00'),
  reorderLevel: _s(j['reorder_level'], '0'),
  isPerishable: j['is_perishable'] == true,
  status: _s(j['status'], 'active'),
);

Warehouse warehouseFromJson(JsonMap j) {
  final branch = _m(j['branch']);
  final incharge = j['warehouse_incharge'];
  return Warehouse(
    id: _s(j['id']),
    name: _s(j['name']),
    branchId: _s(branch['id'] ?? j['branch_id']),
    branchName: _s(branch['name']),
    address: _s(j['address']),
    phone: _s(j['phone_number']),
    inchargeName: incharge is Map ? _s(incharge['full_name']) : null,
    isDefaultSale: j['is_default_sale_warehouse'] == true,
    status: _s(j['status'], 'active'),
  );
}

StockItem stockFromJson(JsonMap j) {
  final ing = _m(j['ingredient']);
  final wh = _m(j['warehouse']);
  return StockItem(
    id: _s(j['id']),
    ingredientId: _s(ing['id'] ?? j['ingredient_id']),
    ingredientName: _s(ing['name']),
    sku: _s(ing['sku']),
    unitShort: _unitShort(ing['unit']),
    warehouseId: _s(wh['id'] ?? j['warehouse_id']),
    warehouseName: _s(wh['name']),
    branchId: _s(_m(j['branch'])['id'] ?? j['branch_id']),
    quantity: _s(j['quantity'], '0'),
    avgCost: _s(j['avg_cost'], '0.00'),
    isLowStock: j['is_low_stock'] == true,
    reorderLevel: _s(ing['reorder_level'], '0'),
  );
}

AdjustmentType _adjType(Object? v) => switch (v) {
  'ADD' => AdjustmentType.add,
  'REMOVE' => AdjustmentType.remove,
  _ => AdjustmentType.set,
};

String adjTypeToApi(AdjustmentType t) => switch (t) {
  AdjustmentType.add => 'ADD',
  AdjustmentType.remove => 'REMOVE',
  AdjustmentType.set => 'SET',
};

AdjustmentReason _reason(Object? v) => switch (v) {
  'COUNT_CORRECTION' => AdjustmentReason.countCorrection,
  'OPENING_STOCK' => AdjustmentReason.openingStock,
  'DAMAGED' => AdjustmentReason.damaged,
  'EXPIRED' => AdjustmentReason.expired,
  'LOST' => AdjustmentReason.lost,
  'FOUND' => AdjustmentReason.found,
  _ => AdjustmentReason.other,
};

String reasonToApi(AdjustmentReason r) => switch (r) {
  AdjustmentReason.countCorrection => 'COUNT_CORRECTION',
  AdjustmentReason.openingStock => 'OPENING_STOCK',
  AdjustmentReason.damaged => 'DAMAGED',
  AdjustmentReason.expired => 'EXPIRED',
  AdjustmentReason.lost => 'LOST',
  AdjustmentReason.found => 'FOUND',
  AdjustmentReason.other => 'OTHER',
};

StockAdjustment adjustmentFromJson(JsonMap j) {
  final ing = _m(j['ingredient']);
  return StockAdjustment(
    id: _s(j['id']),
    ingredientName: _s(ing['name']),
    sku: _s(ing['sku']),
    unitShort: _unitShort(ing['unit']),
    warehouseName: _s(_m(j['warehouse'])['name']),
    type: _adjType(j['adjustment_type']),
    reason: _reason(j['reason']),
    quantity: _s(j['quantity'], '0'),
    previousQuantity: _s(j['previous_quantity'], '0'),
    newQuantity: _s(j['new_quantity'], '0'),
    difference: _s(j['difference'], '0'),
    note: _s(j['note']),
    createdBy: _s(j['created_by_email']),
    createdAt: _dt(j['created_at']),
  );
}

StockUsage usageFromJson(JsonMap j) => StockUsage(
  id: _s(j['id']),
  ingredientId: _s(_m(j['ingredient'])['id'] ?? j['ingredient_id']),
  warehouseId: _s(_m(j['warehouse'])['id'] ?? j['warehouse_id']),
  quantity: _s(j['quantity'], '0'),
  unitCost: _s(j['unit_cost'], '0.00'),
  reason: _s(j['reason']),
  note: _s(j['note']),
  createdAt: _dt(j['created_at']),
);

MovementType _movement(Object? v) => switch (v) {
  'PURCHASE' => MovementType.purchase,
  'SALE' => MovementType.sale,
  'SALE_RETURN' => MovementType.saleReturn,
  'CONSUMPTION' => MovementType.consumption,
  'WASTAGE' => MovementType.wastage,
  'TRANSFER_IN' => MovementType.transferIn,
  'TRANSFER_OUT' => MovementType.transferOut,
  'ADJUSTMENT_IN' => MovementType.adjustmentIn,
  'ADJUSTMENT_OUT' => MovementType.adjustmentOut,
  _ => MovementType.unknown,
};

String movementToApi(MovementType t) => switch (t) {
  MovementType.purchase => 'PURCHASE',
  MovementType.sale => 'SALE',
  MovementType.saleReturn => 'SALE_RETURN',
  MovementType.consumption => 'CONSUMPTION',
  MovementType.wastage => 'WASTAGE',
  MovementType.transferIn => 'TRANSFER_IN',
  MovementType.transferOut => 'TRANSFER_OUT',
  MovementType.adjustmentIn => 'ADJUSTMENT_IN',
  MovementType.adjustmentOut => 'ADJUSTMENT_OUT',
  MovementType.unknown => '',
};

StockMovement movementFromJson(JsonMap j) {
  final ing = _m(j['ingredient']);
  return StockMovement(
    id: _s(j['id']),
    ingredientId: _s(ing['id']),
    ingredientName: _s(ing['name']),
    sku: _s(ing['sku']),
    unitShort: _unitShort(ing['unit']),
    warehouseName: _s(_m(j['warehouse'])['name']),
    type: _movement(j['movement_type']),
    quantity: _s(j['quantity'], '0'),
    unitCost: _s(j['unit_cost'], '0.00'),
    value: _s(j['value'], '0.00'),
    note: _s(j['note']),
    createdBy: _s(j['created_by_email']),
    createdAt: _dt(j['created_at']),
  );
}

BranchTransfer transferFromJson(JsonMap j) => BranchTransfer(
  id: _s(j['id']),
  transferNo: _s(j['transfer_no']),
  fromBranchId: _s(j['from_branch_id']),
  fromWarehouseId: _s(j['from_warehouse_id']),
  toBranchId: _s(j['to_branch_id']),
  toWarehouseId: _s(j['to_warehouse_id']),
  date: _s(j['transfer_date']),
  status: switch (j['status']) {
    'DRAFT' => TransferStatus.draft,
    'COMPLETED' => TransferStatus.completed,
    _ => TransferStatus.other,
  },
  notes: _s(j['notes']),
  items: [
    for (final i in (j['items'] as List? ?? const []).cast<JsonMap>())
      TransferItem(
        ingredientId: _s(i['ingredient_id']),
        quantity: _s(i['quantity'], '0'),
        unitCost: _s(i['unit_cost']),
      ),
  ],
);

// ---- request bodies
JsonMap unitBody(UnitInput i) => {
  'name': i.name,
  'short_name': i.shortName,
  'status': 'active',
};
JsonMap categoryBody(CategoryInput i) => {
  'name': i.name,
  'description': i.description,
  'status': 'active',
};
JsonMap ingredientBody(IngredientInput i) => {
  'name': i.name,
  'sku': i.sku,
  'category_id': i.categoryId,
  'unit_id': i.unitId,
  'cost_per_unit': i.costPerUnit,
  'reorder_level': i.reorderLevel,
  'is_perishable': i.isPerishable,
  'status': 'active',
};
JsonMap adjustmentBody(AdjustmentInput i) => {
  'branch_id': i.branchId,
  'warehouse_id': i.warehouseId,
  'ingredient_id': i.ingredientId,
  'adjustment_type': adjTypeToApi(i.type),
  'quantity': i.quantity,
  'reason': reasonToApi(i.reason),
  if (i.unitCost != null && i.unitCost!.isNotEmpty) 'unit_cost': i.unitCost,
  if (i.note.isNotEmpty) 'note': i.note,
};
JsonMap usageBody(UsageInput i, {required bool withReason}) => {
  'branch_id': i.branchId,
  'warehouse_id': i.warehouseId,
  'ingredient_id': i.ingredientId,
  'quantity': i.quantity,
  if (withReason) 'reason': i.reason,
  if (i.note.isNotEmpty) 'note': i.note,
};
JsonMap transferBody(TransferInput i) => {
  'from_branch_id': i.fromBranchId,
  'from_warehouse_id': i.fromWarehouseId,
  'to_branch_id': i.toBranchId,
  'to_warehouse_id': i.toWarehouseId,
  'transfer_date': i.date,
  'status': i.complete ? 'COMPLETED' : 'DRAFT',
  if (i.notes.isNotEmpty) 'notes': i.notes,
  'items': [
    for (final it in i.items)
      {'ingredient_id': it.ingredientId, 'quantity': it.quantity},
  ],
};
JsonMap warehouseBody(WarehouseInput i) => {
  'name': i.name,
  'branch_id': i.branchId,
  'address': i.address,
  'phone_number': i.phone,
  'is_default_sale_warehouse': i.isDefaultSale,
  'status': i.active ? 'active' : 'inactive',
};
