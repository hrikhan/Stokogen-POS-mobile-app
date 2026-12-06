import '../../../core/network/paginated.dart';
import '../domain/money.dart';
import '../domain/order_entities.dart';

List<JsonMap> _list(Object? v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];
String? _id(Object? v) =>
    v is String ? v : (v is Map ? v['id'] as String? : null);
int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

/// JSON -> domain mapping for orders, payments and receipts.
class OrderModels {
  const OrderModels._();

  static Order order(JsonMap j) {
    final branch = j['branch'];
    final customer = j['customer'];
    final waiter = j['waiter'];
    final offer = j['offer'];
    return Order(
      id: j['id'] as String,
      number: (j['order_number'] ?? '') as String,
      branchId: (branch is Map ? branch['id'] : j['branch_id'] ?? '') as String,
      type: OrderType.fromApi(j['order_type'] as String?),
      customer: customer is Map<String, dynamic>
          ? OrderCustomer(
              id: customer['id'] as String,
              name: (customer['full_name'] ?? '') as String,
              phone: (customer['phone'] ?? '') as String,
              loyaltyPoints: _int(customer['loyalty_points']),
            )
          : null,
      tables: _list(j['tables'])
          .map(
            (t) => OrderTable(
              id: t['id'] as String,
              number: '${t['table_number'] ?? ''}',
              status: (t['status'] ?? 'AVAILABLE') as String,
            ),
          )
          .toList(),
      waiterName: waiter is Map ? waiter['full_name'] as String? : null,
      guestCount: j['guest_count'] == null ? null : _int(j['guest_count']),
      subtotal: Money.parse(j['subtotal']),
      discount: Money.parse(j['discount_amount']),
      tax: Money.parse(j['tax_amount']),
      serviceCharge: Money.parse(j['service_charge']),
      deliveryCharge: Money.parse(j['delivery_charge']),
      paid: Money.parse(j['paid_amount']),
      payable: Money.parse(j['payable_amount']),
      paymentStatus: PaymentStatus.fromApi(j['payment_status'] as String?),
      offerCode: offer is Map ? offer['code'] as String? : null,
      offerTitle: offer is Map ? offer['title'] as String? : null,
      notes: (j['notes'] ?? '') as String,
      items: _list(j['items']).map(line).toList(),
      payments: _list(j['payments']).map(payment).toList(),
      createdAt: DateTime.tryParse('${j['created_at']}'),
      shareUrl: j['share_url'] as String?,
    );
  }

  static OrderLine line(JsonMap j) => OrderLine(
    id: j['id'] as String,
    name: (j['item_name'] ?? '') as String,
    quantity: _int(j['quantity']),
    unitPrice: Money.parse(j['unit_price']),
    totalPrice: Money.parse(j['total_price']),
    kitchenStatus: LineStatus.fromApi(j['kitchen_status'] as String?),
    menuItemId: _id(j['menu_item']),
    variantId: _id(j['variant']),
    comboId: _id(j['combo']),
    note: j['note'] as String?,
    addons: _list(j['addons'])
        .map(
          (a) => LineAddon(
            addonId: _id(a['addon']) ?? '',
            name: (a['name'] ?? '') as String,
            price: Money.parse(a['price']),
          ),
        )
        .toList(),
    modifiers: _list(j['modifiers'])
        .map(
          (m) => LineModifier(
            optionId: _id(m['modifier_option']) ?? '',
            group: (m['group_name'] ?? '') as String,
            name: (m['name'] ?? '') as String,
            extraPrice: Money.parse(m['extra_price']),
          ),
        )
        .toList(),
  );

  static Payment payment(JsonMap j) => Payment(
    id: j['id'] as String,
    amount: Money.parse(j['amount']),
    method: PaymentMethod.fromApi(j['payment_method'] as String?),
    status: PaymentRecordStatus.fromApi(j['status'] as String?),
    loyaltyPoints: _int(j['loyalty_points']),
    reference: (j['transaction_reference'] ?? '') as String,
    notes: (j['notes'] ?? '') as String,
    createdAt: DateTime.tryParse('${j['created_at']}'),
  );

  static Receipt receipt(JsonMap j) {
    final business =
        (j['business'] as Map?)?.cast<String, dynamic>() ?? const {};
    final branch = (j['branch'] as Map?)?.cast<String, dynamic>() ?? const {};
    final currency =
        (j['currency'] as Map?)?.cast<String, dynamic>() ?? const {};
    final customer = (j['customer'] as Map?)?.cast<String, dynamic>();
    final loyalty = (j['loyalty'] as Map?)?.cast<String, dynamic>();
    return Receipt(
      number: (j['receipt_number'] ?? '') as String,
      businessName: (business['name'] ?? '') as String,
      businessAddress: (business['address'] ?? '') as String,
      businessPhone: (business['phone_number'] ?? '') as String,
      logoUrl: business['logo'] as String?,
      branchName: (branch['name'] ?? '') as String,
      branchAddress: (branch['address'] ?? '') as String,
      currencyCode: (currency['code'] ?? '') as String,
      orderedAt: (j['ordered_at'] ?? '') as String,
      orderTypeLabel: (j['order_type_display'] ?? '') as String,
      tables: ((j['tables'] as List?) ?? const []).map((e) => '$e').toList(),
      guestCount: j['guest_count'] == null ? null : _int(j['guest_count']),
      waiter: j['waiter'] as String?,
      customerName: customer?['name'] as String?,
      customerPhone: customer?['phone'] as String?,
      items: _list(j['items'])
          .map(
            (i) => ReceiptItem(
              name: (i['name'] ?? '') as String,
              quantity: _int(i['quantity']),
              unitPrice: Money.parse(i['unit_price']),
              totalPrice: Money.parse(i['total_price']),
              addons: _list(i['addons']).map((a) => '${a['name']}').toList(),
              modifiers: _list(
                i['modifiers'],
              ).map((m) => '${m['group']}: ${m['name']}').toList(),
              note: i['note'] as String?,
            ),
          )
          .toList(),
      subtotal: Money.parse(j['subtotal']),
      offerCode: j['offer_code'] as String?,
      discount: Money.parse(j['discount_amount']),
      vatPercent: '${j['vat_tax_percentage'] ?? '0.00'}',
      tax: Money.parse(j['tax_amount']),
      serviceCharge: Money.parse(j['service_charge']),
      deliveryCharge: Money.parse(j['delivery_charge']),
      total: Money.parse(j['total']),
      paid: Money.parse(j['paid_amount']),
      due: Money.parse(j['due_amount']),
      paymentStatus: PaymentStatus.fromApi(j['payment_status'] as String?),
      payments: _list(j['payments'])
          .map(
            (p) => ReceiptPayment(
              method: (p['method_display'] ?? p['method'] ?? '') as String,
              amount: Money.parse(p['amount']),
              reference: (p['transaction_reference'] ?? '') as String,
              paidAt: (p['paid_at'] ?? '') as String,
            ),
          )
          .toList(),
      pointsEarned: loyalty == null ? null : _int(loyalty['points_earned']),
      pointsRedeemed: loyalty == null ? null : _int(loyalty['points_redeemed']),
      pointsBalance: loyalty == null ? null : _int(loyalty['points_balance']),
      notes: (j['notes'] ?? '') as String,
    );
  }

  // ------------------------------------------------------------ requests

  static JsonMap lineBody(OrderLineInput l) => {
    if (l.comboId != null)
      'combo_id': l.comboId
    else ...{
      'menu_item_id': l.menuItemId,
      if (l.variantId != null) 'variant_id': l.variantId,
    },
    'quantity': l.quantity,
    if (l.note.trim().isNotEmpty) 'note': l.note.trim(),
    if (l.addonIds.isNotEmpty)
      'addons': [
        for (final a in l.addonIds) {'addon_id': a},
      ],
    if (l.modifierOptionIds.isNotEmpty)
      'modifiers': [
        for (final m in l.modifierOptionIds) {'modifier_option_id': m},
      ],
  };

  static JsonMap createBody(NewOrder o) => {
    'branch_id': o.branchId,
    'order_type': o.type.api,
    if (o.tableIds.isNotEmpty) 'table_ids': o.tableIds,
    if (o.reservationId != null) 'reservation_id': o.reservationId,
    if (o.customerId != null) 'customer_id': o.customerId,
    if (o.guestCount != null) 'guest_count': o.guestCount,
    if (o.offerId != null)
      'offer_id': o.offerId
    else if (o.manualDiscount != null && o.manualDiscount!.isPositive)
      'discount_amount': o.manualDiscount!.api,
    if (o.serviceCharge != null && o.serviceCharge!.isPositive)
      'service_charge': o.serviceCharge!.api,
    if (o.deliveryCharge != null && o.deliveryCharge!.isPositive)
      'delivery_charge': o.deliveryCharge!.api,
    if (o.notes.trim().isNotEmpty) 'notes': o.notes.trim(),
    'items': o.items.map(lineBody).toList(),
  };

  static JsonMap patchBody(OrderPatch p) => {
    if (p.items != null) 'items': p.items!.map(lineBody).toList(),
    if (p.notes != null) 'notes': p.notes!.trim(),
    if (p.clearCustomer)
      'customer_id': null
    else if (p.customerId != null)
      'customer_id': p.customerId,
    if (p.guestCount != null) 'guest_count': p.guestCount,
    if (p.tableIds != null) 'table_ids': p.tableIds,
    if (p.offerId != null)
      'offer_id': p.offerId
    else if (p.manualDiscount != null)
      'discount_amount': p.manualDiscount!.api,
    if (p.serviceCharge != null) 'service_charge': p.serviceCharge!.api,
    if (p.deliveryCharge != null) 'delivery_charge': p.deliveryCharge!.api,
  };

  static JsonMap paymentBody(PaymentRequest r) => switch (r) {
    MoneyPaymentRequest() => {
      'order_id': r.orderId,
      'payment_method': r.method.api,
      'amount': r.amount.api,
      'status': 'COMPLETED',
      if (r.reference.trim().isNotEmpty)
        'transaction_reference': r.reference.trim(),
      if (r.notes.trim().isNotEmpty) 'notes': r.notes.trim(),
    },
    PointsPaymentRequest() => {
      'order_id': r.orderId,
      'payment_method': 'LOYALTY_POINTS',
      'loyalty_points': r.points,
    },
    SplitPaymentRequest() => {
      'order_id': r.orderId,
      'loyalty_points': r.points,
      'payment_method': r.method.api,
      if (r.amount != null) 'amount': r.amount!.api,
      if (r.reference.trim().isNotEmpty)
        'transaction_reference': r.reference.trim(),
      if (r.notes.trim().isNotEmpty) 'notes': r.notes.trim(),
    },
  };
}
