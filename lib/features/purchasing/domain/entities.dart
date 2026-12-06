import 'package:equatable/equatable.dart';

// ---- Lookups (small read models owned by this feature) ----------------------

class IngredientRef extends Equatable {
  const IngredientRef({
    required this.id,
    required this.name,
    required this.unit,
    required this.costPerUnit,
  });
  final String id;
  final String name;
  final String unit;
  final String costPerUnit;
  @override
  List<Object?> get props => [id, name, unit, costPerUnit];
}

class WarehouseRef extends Equatable {
  const WarehouseRef({required this.id, required this.name});
  final String id;
  final String name;
  @override
  List<Object?> get props => [id, name];
}

class MenuItemRef extends Equatable {
  const MenuItemRef({required this.id, required this.name});
  final String id;
  final String name;
  @override
  List<Object?> get props => [id, name];
}

// ---- Suppliers --------------------------------------------------------------

class Supplier extends Equatable {
  const Supplier({
    required this.id,
    required this.name,
    this.contactPerson = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.taxNumber = '',
    this.openingBalance = '0.00',
    this.currentBalance = '0.00',
    this.status = 'active',
  });

  final String id;
  final String name;
  final String contactPerson;
  final String email;
  final String phone;
  final String address;
  final String taxNumber;
  final String openingBalance;
  final String currentBalance;
  final String status;

  bool get isActive => status == 'active';

  @override
  List<Object?> get props => [
    id,
    name,
    contactPerson,
    email,
    phone,
    address,
    taxNumber,
    openingBalance,
    currentBalance,
    status,
  ];
}

class SupplierDraft extends Equatable {
  const SupplierDraft({
    this.id,
    required this.name,
    this.contactPerson = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.taxNumber = '',
    this.openingBalance = '0.00',
    this.status = 'active',
  });
  final String? id;
  final String name;
  final String contactPerson;
  final String email;
  final String phone;
  final String address;
  final String taxNumber;
  final String openingBalance;
  final String status;
  @override
  List<Object?> get props => [
    id,
    name,
    contactPerson,
    email,
    phone,
    address,
    taxNumber,
    openingBalance,
    status,
  ];
}

class StatementEntry extends Equatable {
  const StatementEntry({
    required this.date,
    required this.type,
    required this.reference,
    required this.debit,
    required this.credit,
    required this.balance,
  });
  final String date;
  final String type;
  final String reference;
  final String debit;
  final String credit;
  final String balance;
  @override
  List<Object?> get props => [date, type, reference, debit, credit, balance];
}

class SupplierStatement extends Equatable {
  const SupplierStatement({
    required this.supplierName,
    required this.openingBalance,
    required this.totalPurchases,
    required this.totalPayments,
    required this.closingBalance,
    required this.entries,
  });
  final String supplierName;
  final String openingBalance;
  final String totalPurchases;
  final String totalPayments;
  final String closingBalance;
  final List<StatementEntry> entries;
  @override
  List<Object?> get props => [
    supplierName,
    openingBalance,
    totalPurchases,
    totalPayments,
    closingBalance,
    entries,
  ];
}

// ---- Purchase orders --------------------------------------------------------

enum PoStatus {
  draft('DRAFT', 'Draft'),
  ordered('ORDERED', 'Ordered'),
  partialReceived('PARTIAL_RECEIVED', 'Partly received'),
  received('RECEIVED', 'Received'),
  cancelled('CANCELLED', 'Cancelled');

  const PoStatus(this.api, this.label);
  final String api;
  final String label;

  static PoStatus fromApi(String? v) => PoStatus.values.firstWhere(
    (s) => s.api == v,
    orElse: () => PoStatus.draft,
  );

  bool get canReceive => this == ordered || this == partialReceived;
}

class PoItem extends Equatable {
  const PoItem({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.receivedQuantity,
    this.note,
  });
  final String id;
  final String ingredientId;
  final String ingredientName;
  final String unit;
  final String quantity;
  final String unitPrice;
  final String totalPrice;
  final String receivedQuantity;
  final String? note;

  double get remaining =>
      (double.tryParse(quantity) ?? 0) -
      (double.tryParse(receivedQuantity) ?? 0);

  @override
  List<Object?> get props => [
    id,
    ingredientId,
    ingredientName,
    unit,
    quantity,
    unitPrice,
    totalPrice,
    receivedQuantity,
    note,
  ];
}

class PurchaseOrder extends Equatable {
  const PurchaseOrder({
    required this.id,
    required this.number,
    required this.branchId,
    required this.warehouseId,
    required this.warehouseName,
    required this.supplierId,
    required this.supplierName,
    required this.purchaseDate,
    required this.status,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.shipping,
    required this.paid,
    required this.payable,
    required this.paymentStatus,
    required this.items,
    this.expectedDate,
    this.notes = '',
  });

  final String id;
  final String number;
  final String branchId;
  final String warehouseId;
  final String warehouseName;
  final String supplierId;
  final String supplierName;
  final String purchaseDate;
  final String? expectedDate;
  final PoStatus status;
  final String subtotal;
  final String discount;
  final String tax;
  final String shipping;
  final String paid;
  final String payable;
  final String paymentStatus;
  final String notes;
  final List<PoItem> items;

  double get due =>
      (double.tryParse(payable) ?? 0) - (double.tryParse(paid) ?? 0);

  /// Orders with payments or received goods cannot be deleted.
  bool get canDelete =>
      (double.tryParse(paid) ?? 0) == 0 &&
      items.every((i) => (double.tryParse(i.receivedQuantity) ?? 0) == 0);

  @override
  List<Object?> get props => [
    id,
    number,
    status,
    paid,
    payable,
    items,
    notes,
    warehouseId,
    supplierId,
  ];
}

class PoLineDraft extends Equatable {
  const PoLineDraft({
    required this.ingredientId,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    this.note = '',
  });
  final String ingredientId;
  final String name;
  final String unit;
  final String quantity;
  final String unitPrice;
  final String note;

  double get total =>
      (double.tryParse(quantity) ?? 0) * (double.tryParse(unitPrice) ?? 0);

  PoLineDraft copyWith({String? quantity, String? unitPrice, String? note}) =>
      PoLineDraft(
        ingredientId: ingredientId,
        name: name,
        unit: unit,
        quantity: quantity ?? this.quantity,
        unitPrice: unitPrice ?? this.unitPrice,
        note: note ?? this.note,
      );

  @override
  List<Object?> get props => [
    ingredientId,
    name,
    unit,
    quantity,
    unitPrice,
    note,
  ];
}

class PoDraft extends Equatable {
  const PoDraft({
    this.id,
    required this.branchId,
    required this.warehouseId,
    required this.supplierId,
    required this.purchaseDate,
    this.expectedDate,
    this.status = PoStatus.ordered,
    this.discount = '0.00',
    this.tax = '0.00',
    this.shipping = '0.00',
    this.paidAmount,
    this.notes = '',
    required this.items,
  });

  final String? id;
  final String branchId;
  final String warehouseId;
  final String supplierId;
  final String purchaseDate;
  final String? expectedDate;
  final PoStatus status;
  final String discount;
  final String tax;
  final String shipping;

  /// Create only (recorded as an OTHER payment by the API).
  final String? paidAmount;
  final String notes;
  final List<PoLineDraft> items;

  @override
  List<Object?> get props => [
    id,
    branchId,
    warehouseId,
    supplierId,
    purchaseDate,
    expectedDate,
    status,
    discount,
    tax,
    shipping,
    paidAmount,
    notes,
    items,
  ];
}

// ---- Goods received ---------------------------------------------------------

class GrnItem extends Equatable {
  const GrnItem({
    required this.id,
    required this.purchaseItemId,
    required this.productName,
    required this.receivedQuantity,
    required this.purchasePrice,
  });
  final String id;
  final String purchaseItemId;
  final String productName;
  final String receivedQuantity;
  final String purchasePrice;
  @override
  List<Object?> get props => [
    id,
    purchaseItemId,
    productName,
    receivedQuantity,
    purchasePrice,
  ];
}

class GoodsReceipt extends Equatable {
  const GoodsReceipt({
    required this.id,
    required this.grnNo,
    required this.purchaseId,
    required this.receivedDate,
    required this.items,
    this.notes = '',
    this.createdBy = '',
  });
  final String id;
  final String grnNo;
  final String purchaseId;
  final String receivedDate;
  final String notes;
  final String createdBy;
  final List<GrnItem> items;
  @override
  List<Object?> get props => [
    id,
    grnNo,
    purchaseId,
    receivedDate,
    notes,
    items,
  ];
}

class ReceiveLine extends Equatable {
  const ReceiveLine({
    required this.purchaseItemId,
    required this.quantity,
    required this.price,
  });
  final String purchaseItemId;
  final String quantity;
  final String price;
  @override
  List<Object?> get props => [purchaseItemId, quantity, price];
}

class ReceiveDraft extends Equatable {
  const ReceiveDraft({
    required this.purchaseId,
    required this.date,
    this.notes = '',
    required this.lines,
  });
  final String purchaseId;
  final String date;
  final String notes;
  final List<ReceiveLine> lines;
  @override
  List<Object?> get props => [purchaseId, date, notes, lines];
}

// ---- Supplier payments ------------------------------------------------------

enum PayMethod {
  cash('CASH', 'Cash'),
  bankTransfer('BANK_TRANSFER', 'Bank transfer'),
  cheque('CHEQUE', 'Cheque'),
  mobileBanking('MOBILE_BANKING', 'Mobile banking'),
  card('CARD', 'Card'),
  other('OTHER', 'Other');

  const PayMethod(this.api, this.label);
  final String api;
  final String label;
  static PayMethod fromApi(String? v) => PayMethod.values.firstWhere(
    (m) => m.api == v,
    orElse: () => PayMethod.other,
  );
}

class SupplierPayment extends Equatable {
  const SupplierPayment({
    required this.id,
    required this.number,
    required this.supplierId,
    required this.supplierName,
    required this.amount,
    required this.method,
    required this.date,
    required this.status,
    this.purchaseOrderId,
    this.purchaseNumber,
    this.reference = '',
    this.note = '',
    this.voidReason = '',
  });
  final String id;
  final String number;
  final String supplierId;
  final String supplierName;
  final String? purchaseOrderId;
  final String? purchaseNumber;
  final String amount;
  final PayMethod method;
  final String date;
  final String status;
  final String reference;
  final String note;
  final String voidReason;

  bool get isVoid => status == 'VOID';

  @override
  List<Object?> get props => [
    id,
    number,
    amount,
    method,
    date,
    status,
    voidReason,
  ];
}

class PaymentDraft extends Equatable {
  const PaymentDraft({
    this.purchaseOrderId,
    this.supplierId,
    required this.amount,
    required this.method,
    required this.date,
    this.reference = '',
    this.note = '',
  });
  final String? purchaseOrderId;
  final String? supplierId;
  final String amount;
  final PayMethod method;
  final String date;
  final String reference;
  final String note;
  @override
  List<Object?> get props => [
    purchaseOrderId,
    supplierId,
    amount,
    method,
    date,
    reference,
    note,
  ];
}

// ---- Recipes ----------------------------------------------------------------

class RecipeLine extends Equatable {
  const RecipeLine({
    required this.id,
    required this.menuItemId,
    required this.ingredientId,
    required this.ingredientName,
    required this.unit,
    required this.quantity,
    this.variantId,
    this.variantName,
    this.note = '',
  });
  final String id;
  final String menuItemId;
  final String? variantId;
  final String? variantName;
  final String ingredientId;
  final String ingredientName;
  final String unit;
  final String quantity;
  final String note;
  @override
  List<Object?> get props => [
    id,
    menuItemId,
    variantId,
    ingredientId,
    quantity,
    note,
  ];
}

class RecipeDraft extends Equatable {
  const RecipeDraft({
    this.id,
    required this.menuItemId,
    required this.ingredientId,
    required this.quantity,
    this.variantId,
    this.note = '',
  });
  final String? id;
  final String menuItemId;
  final String? variantId;
  final String ingredientId;
  final String quantity;
  final String note;
  @override
  List<Object?> get props => [
    id,
    menuItemId,
    variantId,
    ingredientId,
    quantity,
    note,
  ];
}
