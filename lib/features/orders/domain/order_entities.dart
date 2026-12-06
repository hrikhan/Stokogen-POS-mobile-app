import 'package:equatable/equatable.dart';

import 'money.dart';

enum OrderType {
  dineIn('DINE_IN', 'Dine in'),
  takeaway('TAKEAWAY', 'Takeaway'),
  delivery('DELIVERY', 'Delivery'),
  online('ONLINE', 'Online');

  const OrderType(this.api, this.label);
  final String api;
  final String label;

  static OrderType fromApi(String? v) => OrderType.values.firstWhere(
    (e) => e.api == v,
    orElse: () => OrderType.dineIn,
  );
}

enum PaymentStatus {
  unpaid('UNPAID', 'Unpaid'),
  partial('PARTIAL', 'Partial'),
  paid('PAID', 'Paid'),
  refunded('REFUNDED', 'Refunded');

  const PaymentStatus(this.api, this.label);
  final String api;
  final String label;

  static PaymentStatus fromApi(String? v) => PaymentStatus.values.firstWhere(
    (e) => e.api == v,
    orElse: () => PaymentStatus.unpaid,
  );
}

enum PaymentMethod {
  cash('CASH', 'Cash'),
  card('CARD', 'Card'),
  mobileBanking('MOBILE_BANKING', 'Mobile banking'),
  bankTransfer('BANK_TRANSFER', 'Bank transfer'),
  loyaltyPoints('LOYALTY_POINTS', 'Loyalty points'),
  other('OTHER', 'Other');

  const PaymentMethod(this.api, this.label);
  final String api;
  final String label;

  static PaymentMethod fromApi(String? v) => PaymentMethod.values.firstWhere(
    (e) => e.api == v,
    orElse: () => PaymentMethod.other,
  );
}

enum PaymentRecordStatus {
  completed('COMPLETED', 'Completed'),
  pending('PENDING', 'Pending'),
  failed('FAILED', 'Failed'),
  refunded('REFUNDED', 'Refunded');

  const PaymentRecordStatus(this.api, this.label);
  final String api;
  final String label;

  static PaymentRecordStatus fromApi(String? v) =>
      PaymentRecordStatus.values.firstWhere(
        (e) => e.api == v,
        orElse: () => PaymentRecordStatus.completed,
      );
}

enum LineStatus {
  pending('PENDING', 'Pending'),
  preparing('PREPARING', 'Preparing'),
  ready('READY', 'Ready'),
  served('SERVED', 'Served'),
  cancelled('CANCELLED', 'Cancelled');

  const LineStatus(this.api, this.label);
  final String api;
  final String label;

  static LineStatus fromApi(String? v) => LineStatus.values.firstWhere(
    (e) => e.api == v,
    orElse: () => LineStatus.pending,
  );
}

class OrderTable extends Equatable {
  const OrderTable({
    required this.id,
    required this.number,
    required this.status,
  });
  final String id;
  final String number;
  final String status; // AVAILABLE | OCCUPIED | RESERVED

  bool get isOccupied => status == 'OCCUPIED';

  @override
  List<Object?> get props => [id, number, status];
}

class OrderCustomer extends Equatable {
  const OrderCustomer({
    required this.id,
    required this.name,
    this.phone = '',
    this.loyaltyPoints = 0,
  });
  final String id;
  final String name;
  final String phone;
  final int loyaltyPoints;

  @override
  List<Object?> get props => [id, name, phone, loyaltyPoints];
}

class LineAddon extends Equatable {
  const LineAddon({
    required this.addonId,
    required this.name,
    required this.price,
  });
  final String addonId;
  final String name;
  final Money price;

  @override
  List<Object?> get props => [addonId, name, price];
}

class LineModifier extends Equatable {
  const LineModifier({
    required this.optionId,
    required this.group,
    required this.name,
    required this.extraPrice,
  });
  final String optionId;
  final String group;
  final String name;
  final Money extraPrice;

  @override
  List<Object?> get props => [optionId, group, name, extraPrice];
}

class OrderLine extends Equatable {
  const OrderLine({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.kitchenStatus,
    this.menuItemId,
    this.variantId,
    this.comboId,
    this.note,
    this.addons = const [],
    this.modifiers = const [],
  });

  final String id;
  final String name;
  final int quantity;

  /// Excludes add-ons and modifier extras.
  final Money unitPrice;
  final Money totalPrice;
  final LineStatus kitchenStatus;
  final String? menuItemId;
  final String? variantId;
  final String? comboId;
  final String? note;
  final List<LineAddon> addons;
  final List<LineModifier> modifiers;

  @override
  List<Object?> get props => [
    id,
    name,
    quantity,
    unitPrice,
    totalPrice,
    kitchenStatus,
    menuItemId,
    variantId,
    comboId,
    note,
    addons,
    modifiers,
  ];
}

class Payment extends Equatable {
  const Payment({
    required this.id,
    required this.amount,
    required this.method,
    required this.status,
    this.loyaltyPoints = 0,
    this.reference = '',
    this.notes = '',
    this.createdAt,
  });
  final String id;
  final Money amount;
  final PaymentMethod method;
  final PaymentRecordStatus status;
  final int loyaltyPoints;
  final String reference;
  final String notes;
  final DateTime? createdAt;

  bool get isCompleted => status == PaymentRecordStatus.completed;

  @override
  List<Object?> get props => [
    id,
    amount,
    method,
    status,
    loyaltyPoints,
    reference,
    notes,
    createdAt,
  ];
}

class Order extends Equatable {
  const Order({
    required this.id,
    required this.number,
    required this.branchId,
    required this.type,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.serviceCharge,
    required this.deliveryCharge,
    required this.paid,
    required this.payable,
    required this.paymentStatus,
    this.customer,
    this.tables = const [],
    this.waiterName,
    this.guestCount,
    this.offerCode,
    this.offerTitle,
    this.notes = '',
    this.items = const [],
    this.payments = const [],
    this.createdAt,
    this.shareUrl,
  });

  final String id;
  final String number;
  final String branchId;
  final OrderType type;
  final OrderCustomer? customer;
  final List<OrderTable> tables;
  final String? waiterName;
  final int? guestCount;
  final Money subtotal;
  final Money discount;
  final Money tax;
  final Money serviceCharge;
  final Money deliveryCharge;
  final Money paid;
  final Money payable;
  final PaymentStatus paymentStatus;
  final String? offerCode;
  final String? offerTitle;
  final String notes;
  final List<OrderLine> items;
  final List<Payment> payments;
  final DateTime? createdAt;
  final String? shareUrl;

  Money get due => (payable - paid).max(Money.zero);
  bool get hasOccupiedTables => tables.any((t) => t.isOccupied);
  bool get isFullyPaid =>
      payable.isPositive ? due.isZero : paymentStatus == PaymentStatus.paid;
  String get tableLabel => tables.map((t) => t.number).join(', ');

  @override
  List<Object?> get props => [
    id,
    number,
    branchId,
    type,
    customer,
    tables,
    waiterName,
    guestCount,
    subtotal,
    discount,
    tax,
    serviceCharge,
    deliveryCharge,
    paid,
    payable,
    paymentStatus,
    offerCode,
    offerTitle,
    notes,
    items,
    payments,
    createdAt,
    shareUrl,
  ];
}

/// List filters. `null` = no filter.
class OrderQuery extends Equatable {
  const OrderQuery({
    required this.branchId,
    this.search = '',
    this.paymentStatus,
    this.type,
    this.customerId,
    this.tableId,
    this.ordering = '-created_at',
  });

  final String branchId;
  final String search;
  final PaymentStatus? paymentStatus;
  final OrderType? type;
  final String? customerId;
  final String? tableId;
  final String ordering;

  OrderQuery copyWith({
    String? search,
    PaymentStatus? paymentStatus,
    OrderType? type,
    bool clearPayment = false,
    bool clearType = false,
  }) => OrderQuery(
    branchId: branchId,
    search: search ?? this.search,
    paymentStatus: clearPayment ? null : (paymentStatus ?? this.paymentStatus),
    type: clearType ? null : (type ?? this.type),
    customerId: customerId,
    tableId: tableId,
    ordering: ordering,
  );

  @override
  List<Object?> get props => [
    branchId,
    search,
    paymentStatus,
    type,
    customerId,
    tableId,
    ordering,
  ];
}

/// One line of a create/update request. IDs only; the server prices it.
class OrderLineInput extends Equatable {
  const OrderLineInput({
    this.menuItemId,
    this.variantId,
    this.comboId,
    required this.quantity,
    this.note = '',
    this.addonIds = const [],
    this.modifierOptionIds = const [],
  });

  final String? menuItemId;
  final String? variantId;
  final String? comboId;
  final int quantity;
  final String note;

  /// Repeat an id to order that add-on several times per unit.
  final List<String> addonIds;
  final List<String> modifierOptionIds;

  @override
  List<Object?> get props => [
    menuItemId,
    variantId,
    comboId,
    quantity,
    note,
    addonIds,
    modifierOptionIds,
  ];
}

class NewOrder extends Equatable {
  const NewOrder({
    required this.branchId,
    required this.type,
    required this.items,
    this.tableIds = const [],
    this.customerId,
    this.guestCount,
    this.offerId,
    this.manualDiscount,
    this.serviceCharge,
    this.deliveryCharge,
    this.notes = '',
    this.reservationId,
  });

  final String branchId;
  final OrderType type;
  final List<OrderLineInput> items;
  final List<String> tableIds;
  final String? customerId;
  final int? guestCount;
  final String? offerId;

  /// Only valid without an offer.
  final Money? manualDiscount;
  final Money? serviceCharge;
  final Money? deliveryCharge;
  final String notes;
  final String? reservationId;

  @override
  List<Object?> get props => [
    branchId,
    type,
    items,
    tableIds,
    customerId,
    guestCount,
    offerId,
    manualDiscount,
    serviceCharge,
    deliveryCharge,
    notes,
  ];
}

/// PATCH body. `items == null` leaves lines untouched; otherwise replaces all.
class OrderPatch extends Equatable {
  const OrderPatch({
    this.items,
    this.notes,
    this.customerId,
    this.guestCount,
    this.tableIds,
    this.offerId,
    this.manualDiscount,
    this.serviceCharge,
    this.deliveryCharge,
    this.clearCustomer = false,
  });

  final List<OrderLineInput>? items;
  final String? notes;
  final String? customerId;
  final bool clearCustomer;
  final int? guestCount;
  final List<String>? tableIds;
  final String? offerId;
  final Money? manualDiscount;
  final Money? serviceCharge;
  final Money? deliveryCharge;

  @override
  List<Object?> get props => [
    items,
    notes,
    customerId,
    clearCustomer,
    guestCount,
    tableIds,
    offerId,
    manualDiscount,
    serviceCharge,
    deliveryCharge,
  ];
}

/// Payment request: money only, points only, or points + money.
sealed class PaymentRequest extends Equatable {
  const PaymentRequest(this.orderId);
  final String orderId;
}

class MoneyPaymentRequest extends PaymentRequest {
  const MoneyPaymentRequest(
    super.orderId, {
    required this.method,
    required this.amount,
    this.reference = '',
    this.notes = '',
  });
  final PaymentMethod method;
  final Money amount;
  final String reference;
  final String notes;

  @override
  List<Object?> get props => [orderId, method, amount, reference, notes];
}

class PointsPaymentRequest extends PaymentRequest {
  const PointsPaymentRequest(super.orderId, {required this.points});
  final int points;

  @override
  List<Object?> get props => [orderId, points];
}

class SplitPaymentRequest extends PaymentRequest {
  const SplitPaymentRequest(
    super.orderId, {
    required this.points,
    required this.method,
    this.amount,
    this.reference = '',
    this.notes = '',
  });
  final int points;
  final PaymentMethod method;

  /// Money part; null = the rest of the order after the points.
  final Money? amount;
  final String reference;
  final String notes;

  @override
  List<Object?> get props => [
    orderId,
    points,
    method,
    amount,
    reference,
    notes,
  ];
}

// ---------------------------------------------------------------- receipt

class ReceiptItem extends Equatable {
  const ReceiptItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.addons = const [],
    this.modifiers = const [],
    this.note,
  });
  final String name;
  final int quantity;
  final Money unitPrice;
  final Money totalPrice;
  final List<String> addons;
  final List<String> modifiers;
  final String? note;

  @override
  List<Object?> get props => [
    name,
    quantity,
    unitPrice,
    totalPrice,
    addons,
    modifiers,
    note,
  ];
}

class ReceiptPayment extends Equatable {
  const ReceiptPayment({
    required this.method,
    required this.amount,
    this.reference = '',
    this.paidAt = '',
  });
  final String method;
  final Money amount;
  final String reference;
  final String paidAt;

  @override
  List<Object?> get props => [method, amount, reference, paidAt];
}

class Receipt extends Equatable {
  const Receipt({
    required this.number,
    required this.businessName,
    required this.branchName,
    required this.currencyCode,
    required this.orderTypeLabel,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.serviceCharge,
    required this.deliveryCharge,
    required this.total,
    required this.paid,
    required this.due,
    required this.paymentStatus,
    this.businessAddress = '',
    this.businessPhone = '',
    this.branchAddress = '',
    this.logoUrl,
    this.orderedAt = '',
    this.tables = const [],
    this.guestCount,
    this.waiter,
    this.customerName,
    this.customerPhone,
    this.offerCode,
    this.vatPercent = '0.00',
    this.payments = const [],
    this.pointsEarned,
    this.pointsRedeemed,
    this.pointsBalance,
    this.notes = '',
  });

  final String number;
  final String businessName;
  final String businessAddress;
  final String businessPhone;
  final String branchName;
  final String branchAddress;
  final String? logoUrl;
  final String currencyCode;
  final String orderedAt;
  final String orderTypeLabel;
  final List<String> tables;
  final int? guestCount;
  final String? waiter;
  final String? customerName;
  final String? customerPhone;
  final List<ReceiptItem> items;
  final Money subtotal;
  final String? offerCode;
  final Money discount;
  final String vatPercent;
  final Money tax;
  final Money serviceCharge;
  final Money deliveryCharge;
  final Money total;
  final Money paid;
  final Money due;
  final PaymentStatus paymentStatus;
  final List<ReceiptPayment> payments;
  final int? pointsEarned;
  final int? pointsRedeemed;
  final int? pointsBalance;
  final String notes;

  String fmt(Money m) => m.format(currencyCode);

  @override
  List<Object?> get props => [
    number,
    businessName,
    branchName,
    currencyCode,
    orderTypeLabel,
    items,
    subtotal,
    discount,
    tax,
    serviceCharge,
    deliveryCharge,
    total,
    paid,
    due,
    paymentStatus,
    payments,
    pointsEarned,
    pointsRedeemed,
    pointsBalance,
    notes,
    orderedAt,
    tables,
  ];
}
