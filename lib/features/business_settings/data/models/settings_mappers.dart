import '../../../../core/network/paginated.dart';
import '../../domain/entities/billing_entities.dart';
import '../../domain/entities/business_entities.dart';

String _s(Object? v, [String d = '']) => v == null ? d : '$v';
String? _n(Object? v) => (v == null || '$v'.isEmpty) ? null : '$v';
int _i(Object? v) => (v as num?)?.toInt() ?? int.tryParse('$v') ?? 0;
DateTime? _dt(Object? v) =>
    v == null ? null : DateTime.tryParse('$v')?.toLocal();
List<JsonMap> _list(Object? v) => (v as List? ?? const []).cast<JsonMap>();

Business businessFrom(JsonMap j) => Business(
  id: _s(j['id']),
  name: _s(j['name']),
  contactPerson: _s(j['contact_person']),
  address: _s(j['address']),
  phone: _s(j['phone_number']),
  email: _s(j['email']),
  website: _n(j['website']),
  logoUrl: _n(j['logo']),
  timeZone: _s(j['time_zone'], 'UTC'),
  currency: _s(j['currency']),
  currencySymbol: _s(j['currency_symbol']),
  subscriptionStatus: _n(j['subscription_status']),
);

Map<String, dynamic> businessUpdateJson(BusinessUpdate u) => {
  'name': ?u.name,
  'contact_person': ?u.contactPerson,
  'address': ?u.address,
  'phone_number': ?u.phone,
  'email': ?u.email,
  // An empty website clears it (API accepts null).
  if (u.website != null) 'website': u.website!.isEmpty ? null : u.website,
  'time_zone': ?u.timeZone,
  'currency': ?u.currency,
};

LoyaltySettings loyaltyFrom(JsonMap j) => LoyaltySettings(
  isEnabled: j['is_enabled'] == true,
  earnPoints: _i(j['earn_points']),
  earnPerAmount: _s(j['earn_per_amount'], '100.00'),
  pointValue: _s(j['point_value'], '1.00'),
  minRedeemPoints: _i(j['min_redeem_points']),
  maxRedeemPercent: _i(j['max_redeem_percent']),
);

Map<String, dynamic> loyaltyJson(LoyaltySettings s) => {
  'is_enabled': s.isEnabled,
  'earn_points': s.earnPoints,
  'earn_per_amount': s.earnPerAmount,
  'point_value': s.pointValue,
  'min_redeem_points': s.minRedeemPoints,
  'max_redeem_percent': s.maxRedeemPercent,
};

BranchDetail branchFrom(JsonMap j) {
  final mgr = j['branch_manager'];
  return BranchDetail(
    id: _s(j['id']),
    name: _s(j['name']),
    status: _s(j['status'], 'active'),
    vatPercent: _s(j['vat_tax_percentage'], '0.00'),
    timeZone: _s(j['time_zone']),
    effectiveTimeZone: _s(j['effective_time_zone'], _s(j['time_zone'])),
    address: _n(j['address']),
    phone: _n(j['phone_number']),
    mapUrl: _n(j['map_url']),
    openingTime: _n(j['opening_time']),
    closingTime: _n(j['closing_time']),
    managerName: mgr is Map ? _n(mgr['full_name']) : null,
  );
}

Map<String, dynamic> branchJson(BranchInput i) => {
  'name': i.name,
  'address': i.address ?? '',
  'phone_number': i.phone ?? '',
  'map_url': i.mapUrl ?? '',
  'opening_time': ?i.openingTime,
  'closing_time': ?i.closingTime,
  if (i.vatPercent != null && i.vatPercent!.isNotEmpty)
    'vat_tax_percentage': i.vatPercent,
  'time_zone': i.timeZone,
  'status': i.status,
};

SubscriptionInfo subscriptionFrom(JsonMap j) {
  final plan = (j['plan'] as Map? ?? const {}).cast<String, dynamic>();
  return SubscriptionInfo(
    planName: _s(plan['name'], 'Plan'),
    billingCycle: _n(plan['billing_cycle']),
    finalPrice: _s(j['final_price'], '0.00'),
    isTrial: j['is_trial'] == true,
    isActive: j['is_active'] == true,
    startDate: _dt(j['start_date']),
    endDate: _dt(j['end_date']),
  );
}

UsageLimit usageFrom(JsonMap j) => UsageLimit(
  code: _s(j['code']),
  label: _s(j['label'], _s(j['code'])),
  period: _s(j['period'], 'total'),
  used: _i(j['used']),
  limit: j['limit'] == null ? null : _i(j['limit']),
  reached: j['reached'] == true,
);

PlanOption planFrom(JsonMap j) => PlanOption(
  id: _s(j['id']),
  name: _s(j['name']),
  billingCycle: _s(j['billing_cycle']),
  price: _s(j['price'], '0.00'),
  description: _n(j['description']),
  limits: _list(j['limits'])
      .map(
        (l) => PlanLimitLabel(
          _s(l['label'], _s(l['code'])),
          l['limit_value'] == null ? null : _i(l['limit_value']),
          l['is_unlimited'] == true,
        ),
      )
      .toList(),
);

Invoice invoiceFrom(JsonMap j) {
  final plan = j['plan'];
  return Invoice(
    id: _s(j['id']),
    number: _s(j['number']),
    kind: _s(j['kind']),
    status: _s(j['status']),
    totalAmount: _s(j['total_amount'], '0.00'),
    amountPaid: _s(j['amount_paid'], '0.00'),
    balanceDue: _s(j['balance_due'], '0.00'),
    currencySymbol: _s(j['currency_symbol']),
    isOverdue: j['is_overdue'] == true,
    planName: plan is Map ? _n(plan['name']) : null,
    billingCycle: _n(j['billing_cycle']),
    dueDate: _dt(j['due_date']),
    issuedAt: _dt(j['issued_at']),
    periodStart: _dt(j['period_start']),
    periodEnd: _dt(j['period_end']),
    discountAmount: _s(j['discount_amount'], '0.00'),
    couponCode: _n(j['coupon_code']),
    note: _n(j['note']),
    payments: _list(j['payments'])
        .map(
          (p) => InvoicePayment(
            kind: _s(p['kind']),
            amount: _s(p['amount'], '0.00'),
            method: _s(p['method_display'], _s(p['method'])),
            reference: _n(p['reference']),
            paidAt: _dt(p['paid_at']),
            note: _n(p['note']),
          ),
        )
        .toList(),
  );
}

PaymentInfo paymentInfoFrom(JsonMap j) => PaymentInfo(
  companyName: _s(j['company_name']),
  paymentInstructions: _s(j['payment_instructions']),
  companyEmail: _n(j['company_email']),
  companyPhone: _n(j['company_phone']),
  companyAddress: _n(j['company_address']),
  taxId: _n(j['tax_id']),
  invoiceDueDays: j['invoice_due_days'] == null
      ? null
      : _i(j['invoice_due_days']),
);

CouponCheck couponCheckFrom(JsonMap j) {
  final c = (j['coupon'] as Map? ?? const {}).cast<String, dynamic>();
  final cur = (j['currency'] as Map? ?? const {}).cast<String, dynamic>();
  return CouponCheck(
    code: _s(c['code']),
    discountType: _n(c['discount_type']),
    discountValue: _n(c['discount_value']),
    discountAmount: _s(j['discount_amount'], '0.00'),
    finalPrice: _s(j['final_price'], '0.00'),
    currencySymbol: _s(cur['symbol']),
  );
}
