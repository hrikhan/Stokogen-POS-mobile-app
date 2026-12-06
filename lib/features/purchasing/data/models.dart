import '../domain/entities.dart';

typedef Json = Map<String, dynamic>;

String _s(Object? v, [String d = '']) => v == null ? d : '$v';
Json _m(Object? v) => v is Json ? v : <String, dynamic>{};

class PurchasingModels {
  const PurchasingModels._();

  static IngredientRef ingredient(Json j) => IngredientRef(
    id: _s(j['id']),
    name: _s(j['name']),
    unit: _s(_m(j['unit'])['short_name']),
    costPerUnit: _s(j['cost_per_unit'], '0.00'),
  );

  static WarehouseRef warehouse(Json j) =>
      WarehouseRef(id: _s(j['id']), name: _s(j['name']));

  static MenuItemRef menuItem(Json j) =>
      MenuItemRef(id: _s(j['id']), name: _s(j['name']));

  static Supplier supplier(Json j) => Supplier(
    id: _s(j['id']),
    name: _s(j['name']),
    contactPerson: _s(j['contact_person']),
    email: _s(j['email']),
    phone: _s(j['phone']),
    address: _s(j['address']),
    taxNumber: _s(j['tax_number']),
    openingBalance: _s(j['opening_balance'], '0.00'),
    currentBalance: _s(j['current_balance'], '0.00'),
    status: _s(j['status'], 'active'),
  );

  static Json supplierBody(SupplierDraft d) => {
    'name': d.name,
    'contact_person': d.contactPerson,
    'email': d.email,
    'phone': d.phone,
    'address': d.address,
    'tax_number': d.taxNumber,
    'opening_balance': d.openingBalance,
    'status': d.status,
  };

  static SupplierStatement statement(Json j) => SupplierStatement(
    supplierName: _s(_m(j['supplier'])['name']),
    openingBalance: _s(j['opening_balance'], '0.00'),
    totalPurchases: _s(j['total_purchases'], '0.00'),
    totalPayments: _s(j['total_payments'], '0.00'),
    closingBalance: _s(j['closing_balance'], '0.00'),
    entries: [
      for (final e in (j['entries'] as List? ?? const []).cast<Json>())
        StatementEntry(
          date: _s(e['date']),
          type: _s(e['type']),
          reference: _s(e['reference']),
          debit: _s(e['debit'], '0.00'),
          credit: _s(e['credit'], '0.00'),
          balance: _s(e['balance'], '0.00'),
        ),
    ],
  );

  static PoItem poItem(Json j) {
    final ing = _m(j['ingredient']);
    return PoItem(
      id: _s(j['id']),
      ingredientId: _s(j['ingredient_id'] ?? ing['id']),
      ingredientName: _s(ing['name']),
      unit: _s(_m(ing['unit'])['short_name']),
      quantity: _s(j['quantity'], '0.000'),
      unitPrice: _s(j['unit_price'], '0.00'),
      totalPrice: _s(j['total_price'], '0.00'),
      receivedQuantity: _s(j['received_quantity'], '0.000'),
      note: j['note'] as String?,
    );
  }

  static PurchaseOrder purchaseOrder(Json j) => PurchaseOrder(
    id: _s(j['id']),
    number: _s(j['purchase_number']),
    branchId: _s(j['branch_id'] ?? _m(j['branch'])['id']),
    warehouseId: _s(j['warehouse_id'] ?? _m(j['warehouse'])['id']),
    warehouseName: _s(_m(j['warehouse'])['name']),
    supplierId: _s(j['supplier_id'] ?? _m(j['supplier'])['id']),
    supplierName: _s(_m(j['supplier'])['name']),
    purchaseDate: _s(j['purchase_date']),
    expectedDate: j['expected_delivery_date'] as String?,
    status: PoStatus.fromApi(j['status'] as String?),
    subtotal: _s(j['subtotal'], '0.00'),
    discount: _s(j['discount_amount'], '0.00'),
    tax: _s(j['tax_amount'], '0.00'),
    shipping: _s(j['shipping_charge'], '0.00'),
    paid: _s(j['paid_amount'], '0.00'),
    payable: _s(j['payable_amount'], '0.00'),
    paymentStatus: _s(j['payment_status']),
    notes: _s(j['notes']),
    items: [
      for (final i in (j['items'] as List? ?? const []).cast<Json>()) poItem(i),
    ],
  );

  static Json poBody(PoDraft d, {required bool creating}) => {
    'branch_id': d.branchId,
    'warehouse_id': d.warehouseId,
    'supplier_id': d.supplierId,
    'purchase_date': d.purchaseDate,
    'expected_delivery_date': d.expectedDate,
    'status': d.status.api,
    'discount_amount': d.discount,
    'tax_amount': d.tax,
    'shipping_charge': d.shipping,
    'notes': d.notes,
    if (creating &&
        d.paidAmount != null &&
        (double.tryParse(d.paidAmount!) ?? 0) > 0)
      'paid_amount': d.paidAmount,
    'items': [
      for (final i in d.items)
        {
          'ingredient_id': i.ingredientId,
          'quantity': i.quantity,
          'unit_price': i.unitPrice,
          if (i.note.isNotEmpty) 'note': i.note,
        },
    ],
  };

  static GoodsReceipt receipt(Json j) => GoodsReceipt(
    id: _s(j['id']),
    grnNo: _s(j['grn_no']),
    purchaseId: _s(j['purchase_ref_id'] ?? j['purchase_ref']),
    receivedDate: _s(j['received_date']),
    notes: _s(j['notes']),
    createdBy: _s(_m(j['created_by'])['email']),
    items: [
      for (final i in (j['items'] as List? ?? const []).cast<Json>())
        GrnItem(
          id: _s(i['id']),
          purchaseItemId: _s(i['purchase_item_id']),
          productName: _s(_m(i['product'])['name']),
          receivedQuantity: _s(i['received_quantity'], '0.000'),
          purchasePrice: _s(i['purchase_price'], '0.00'),
        ),
    ],
  );

  static Json receiveBody(ReceiveDraft d) => {
    'purchase_ref_id': d.purchaseId,
    'received_date': d.date,
    if (d.notes.isNotEmpty) 'notes': d.notes,
    'items': [
      for (final l in d.lines)
        {
          'purchase_item_id': l.purchaseItemId,
          'received_quantity': l.quantity,
          'purchase_price': l.price,
        },
    ],
  };

  static SupplierPayment payment(Json j) => SupplierPayment(
    id: _s(j['id']),
    number: _s(j['payment_number']),
    supplierId: _s(_m(j['supplier'])['id']),
    supplierName: _s(_m(j['supplier'])['name']),
    purchaseOrderId: j['purchase_order'] is Map
        ? _s(_m(j['purchase_order'])['id'])
        : null,
    purchaseNumber: j['purchase_order'] is Map
        ? _s(_m(j['purchase_order'])['purchase_number'])
        : null,
    amount: _s(j['amount'], '0.00'),
    method: PayMethod.fromApi(j['payment_method'] as String?),
    date: _s(j['payment_date']),
    status: _s(j['status']),
    reference: _s(j['transaction_reference']),
    note: _s(j['note']),
    voidReason: _s(j['void_reason']),
  );

  static Json paymentBody(PaymentDraft d) => {
    if (d.purchaseOrderId != null) 'purchase_order_id': d.purchaseOrderId,
    if (d.purchaseOrderId == null && d.supplierId != null)
      'supplier_id': d.supplierId,
    'amount': d.amount,
    'payment_method': d.method.api,
    'payment_date': d.date,
    if (d.reference.isNotEmpty) 'transaction_reference': d.reference,
    if (d.note.isNotEmpty) 'note': d.note,
  };

  static RecipeLine recipeLine(Json j) {
    final ing = _m(j['ingredient']);
    return RecipeLine(
      id: _s(j['id']),
      menuItemId: _s(j['menu_item_id']),
      variantId: j['variant_id'] as String?,
      variantName: j['variant_name'] as String?,
      ingredientId: _s(j['ingredient_id'] ?? ing['id']),
      ingredientName: _s(ing['name']),
      unit: _s(_m(ing['unit'])['short_name']),
      quantity: _s(j['quantity'], '0.000'),
      note: _s(j['note']),
    );
  }

  static Json recipeBody(RecipeDraft d) => {
    'menu_item_id': d.menuItemId,
    'variant_id': d.variantId,
    'ingredient_id': d.ingredientId,
    'quantity': d.quantity,
    if (d.note.isNotEmpty) 'note': d.note,
  };
}
