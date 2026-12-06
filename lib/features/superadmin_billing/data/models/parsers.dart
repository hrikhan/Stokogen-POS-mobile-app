import '../../../../core/network/paginated.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/entities/overview.dart';
import '../../domain/entities/revenue.dart';

DateTime? _dt(Object? v) => v is String ? DateTime.tryParse(v) : null;
String _s(Object? v, [String d = '']) => v == null ? d : '$v';
int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double? _d(Object? v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
List<JsonMap> _list(Object? v) =>
    (v as List? ?? const []).whereType<JsonMap>().toList();
JsonMap _m(Object? v) => v is Map<String, dynamic> ? v : <String, dynamic>{};

class BillingParsers {
  const BillingParsers._();

  // ---- revenue
  static RevenueSummary revenue(JsonMap j) {
    final income = _m(j['income']);
    final prev = _m(j['previous_period']);
    final out = _m(j['outstanding']);
    final ren = _m(j['upcoming_renewals']);
    return RevenueSummary(
      currencySymbol: _s(_m(j['currency'])['symbol'], '₹'),
      dateFrom: _s(_m(j['period'])['date_from']),
      dateTo: _s(_m(j['period'])['date_to']),
      gross: _s(income['gross'], '0.00'),
      refunds: _s(income['refunds'], '0.00'),
      net: _s(income['net'], '0.00'),
      paymentsCount: _i(income['payments_count']),
      previousNet: _s(prev['net'], '0.00'),
      growthPercent: _d(j['growth_percent']),
      allTimeNet: _s(_m(j['all_time'])['net'], '0.00'),
      mrr: _s(j['mrr'], '0.00'),
      arr: _s(j['arr'], '0.00'),
      payingBusinesses: _i(j['paying_businesses']),
      arpa: _s(j['arpa'], '0.00'),
      outstandingAmount: _s(out['amount'], '0.00'),
      outstandingInvoices: _i(out['invoices']),
      overdueAmount: _s(out['overdue_amount'], '0.00'),
      overdueInvoices: _i(out['overdue_invoices']),
      renewalCount: _i(ren['count']),
      renewalExpected: _s(ren['expected_amount'], '0.00'),
      renewals: _list(ren['items'])
          .map(
            (r) => Renewal(
              businessId: _s(r['business_id']),
              businessName: _s(r['business_name']),
              planName: _s(r['plan_name']),
              billingCycle: _s(r['billing_cycle']),
              endDate: _dt(r['end_date']),
              expectedAmount: _s(r['expected_amount'], '0.00'),
            ),
          )
          .toList(),
      byPlan: _list(j['by_plan'])
          .map(
            (p) => LabelledAmount(
              '${_s(p['plan_name'])} · ${_s(p['billing_cycle'])}',
              _s(p['net'], '0.00'),
            ),
          )
          .toList(),
      byMethod: _list(j['by_method'])
          .map(
            (p) => LabelledAmount(
              _s(p['method_display'], _s(p['method'])),
              _s(p['net'], '0.00'),
            ),
          )
          .toList(),
      monthly: _list(j['monthly'])
          .map(
            (p) => MonthlyPoint(
              month: _s(p['month']),
              gross: _s(p['gross'], '0.00'),
              refunds: _s(p['refunds'], '0.00'),
              net: _s(p['net'], '0.00'),
            ),
          )
          .toList(),
    );
  }

  // ---- overview
  static OverviewSummary overview(JsonMap j) {
    final b = _m(j['businesses']);
    final s = _m(j['signups']);
    final t = _m(j['trials']);
    final c = _m(j['churn']);
    final mv = _m(j['movements']);
    final risk = _m(j['at_risk']);

    List<RiskRow> rows(String key, {String? noteKey}) => _list(risk[key])
        .map(
          (r) => RiskRow(
            businessId: _s(r['business_id']),
            businessName: _s(r['business_name']),
            planName: r['plan_name'] as String?,
            date: _dt(
              r['grace_ends_at'] ?? r['end_date'] ?? r['last_order_at'],
            ),
            note: noteKey == null ? null : r[noteKey] as String?,
          ),
        )
        .toList();

    return OverviewSummary(
      dateFrom: _s(_m(j['period'])['date_from']),
      dateTo: _s(_m(j['period'])['date_to']),
      counts: BusinessCounts(
        total: _i(b['total']),
        activePaid: _i(b['active_paid']),
        trial: _i(b['trial']),
        grace: _i(b['grace']),
        expired: _i(b['expired']),
        suspended: _i(b['suspended']),
        noSubscription: _i(b['no_subscription']),
      ),
      signupsInPeriod: _i(s['in_period']),
      signupsMonthly: _list(
        s['monthly'],
      ).map((m) => MapEntry(_s(m['month']), _i(m['count']))).toList(),
      trialsStarted: _i(t['started']),
      trialsConverted: _i(t['converted']),
      trialsRunning: _i(t['still_running']),
      trialConversionRate: _d(t['conversion_rate']),
      payingAtStart: _i(c['paying_at_start']),
      churned: _i(c['churned']),
      churnedMrr: _s(c['churned_mrr'], '0.00'),
      churnRate: _d(c['churn_rate']),
      moveNew: _i(mv['new']),
      moveRenewals: _i(mv['renewals']),
      moveUpgrades: _i(mv['upgrades']),
      moveDowngrades: _i(mv['downgrades']),
      moveSwitches: _i(mv['switches']),
      expansionMrr: _s(mv['expansion_mrr'], '0.00'),
      contractionMrr: _s(mv['contraction_mrr'], '0.00'),
      planMix: _list(j['plan_distribution'])
          .map(
            (p) => PlanMix(
              _s(p['plan_name']),
              _s(p['billing_cycle']),
              _i(p['paying']),
              _i(p['trial']),
            ),
          )
          .toList(),
      expiringSoon: rows('expiring_soon'),
      inGrace: rows('in_grace'),
      inactive: rows('inactive'),
      inactiveDays: _i(risk['inactive_days']),
      upsell: _list(j['upsell'])
          .map(
            (u) => UpsellRow(
              businessId: _s(u['business_id']),
              businessName: _s(u['business_name']),
              planName: _s(u['plan_name']),
              limits: _list(u['limits'])
                  .map(
                    (l) =>
                        '${_s(l['label'])} ${_s(l['used'])}/${_s(l['limit'])}',
                  )
                  .toList(),
            ),
          )
          .toList(),
    );
  }

  // ---- business
  static BusinessSummary business(JsonMap j) {
    final sub = j['subscription'];
    final subMap = sub is Map<String, dynamic>
        ? sub
        : const <String, dynamic>{};
    final plan = _m(subMap['plan']);
    return BusinessSummary(
      id: _s(j['id']),
      name: _s(j['name']),
      email: _s(j['email']),
      phone: _s(j['phone_number']),
      contactPerson: _s(j['contact_person']),
      currency: _s(j['currency']),
      subscriptionStatus: _s(j['subscription_status'], 'none'),
      isActive: j['is_active'] != false,
      planName: plan['name'] as String?,
      isTrial: subMap['is_trial'] == true,
      endDate: _dt(subMap['end_date']),
    );
  }

  static BusinessInsights insights(JsonMap j) {
    final b = _m(j['business']);
    final o = _m(j['owner']);
    final s = _m(j['subscription']);
    final bill = _m(j['billing']);
    final act = _m(j['activity']);
    final last = bill['last_payment'];
    String? lastText;
    if (last is Map<String, dynamic>) {
      lastText =
          '${_s(last['amount'])} via ${_s(last['method'])} · ${_s(last['invoice_number'])}';
    }
    return BusinessInsights(
      id: _s(b['id']),
      name: _s(b['name']),
      email: _s(b['email']),
      phone: _s(b['phone_number']),
      isActive: b['is_active'] != false,
      suspensionReason: b['suspension_reason'] as String?,
      joinedAt: _dt(b['joined_date']),
      currency: _s(b['currency']),
      ownerEmail: _s(o['email']),
      ownerLastLogin: _dt(o['last_login']),
      status: _s(s['status'], 'none'),
      planId: s['plan_id'] as String?,
      planName: s['plan_name'] as String?,
      isTrial: s['is_trial'] == true,
      billingCycle: s['billing_cycle'] as String?,
      endDate: _dt(s['end_date']),
      daysLeft: s['days_left'] is num ? (s['days_left'] as num).toInt() : null,
      readOnly: s['read_only'] == true,
      mrr: s['mrr'] as String?,
      usage: _list(j['usage'])
          .map(
            (u) => UsageRow(
              label: _s(u['label'], _s(u['code'])),
              period: _s(u['period']),
              used: _i(u['used']),
              limit: u['limit'] is num ? (u['limit'] as num).toInt() : null,
              reached: u['reached'] == true,
            ),
          )
          .toList(),
      currencySymbol: _s(_m(bill['currency'])['symbol'], '₹'),
      totalBilled: _s(bill['total_billed'], '0.00'),
      totalPaid: _s(bill['total_paid'], '0.00'),
      outstanding: _s(bill['outstanding'], '0.00'),
      lastPaymentText: lastText,
      trialsGranted: _i(bill['trials_granted']),
      recentInvoices: _list(bill['recent_invoices'])
          .map(
            (i) => InvoiceBrief(
              id: _s(i['id']),
              number: _s(i['number']),
              status: _s(i['status']),
              total: _s(i['total_amount'], '0.00'),
              balance: _s(i['balance_due'], '0.00'),
              issuedAt: _dt(i['issued_at']),
            ),
          )
          .toList(),
      branches: _i(act['branches']),
      staff: _i(act['staff']),
      customers: _i(act['customers']),
      ordersTotal: _i(act['orders_total']),
      orders30d: _i(act['orders_last_30_days']),
      lastOrderAt: _dt(act['last_order_at']),
      audit: _list(j['recent_activity'])
          .map(
            (a) => AuditEntry(
              action: _s(a['action']),
              summary: _s(a['summary']),
              actor: _s(a['actor_email']),
              at: _dt(a['created_at']),
            ),
          )
          .toList(),
    );
  }

  static Plan plan(JsonMap j) => Plan(
    id: _s(j['id']),
    name: _s(j['name']),
    billingCycle: _s(j['billing_cycle'], 'monthly'),
    price: _s(j['price'], '0.00'),
    symbol: _s(_m(j['currency'])['symbol'], '₹'),
  );

  // ---- invoices
  static PaymentEntry payment(JsonMap j) => PaymentEntry(
    id: _s(j['id']),
    isRefund: j['kind'] == 'REFUND',
    amount: _s(j['amount'], '0.00'),
    methodDisplay: _s(j['method_display'], _s(j['method'])),
    reference: _s(j['reference']),
    note: _s(j['note']),
    paidAt: _dt(j['paid_at']),
    invoiceId: j['invoice_id'] as String?,
    invoiceNumber: j['invoice_number'] as String?,
    businessName: _m(j['business'])['name'] as String?,
    recordedBy: _m(j['recorded_by'])['email'] as String?,
  );

  static Invoice invoice(JsonMap j) {
    final biz = _m(j['business']);
    final plan = _m(j['plan']);
    return Invoice(
      id: _s(j['id']),
      number: _s(j['number']),
      kind: _s(j['kind'], 'SUBSCRIPTION'),
      status: InvoiceStatus.parse(j['status'] as String?),
      businessId: _s(biz['id']),
      businessName: _s(biz['name']),
      ownerEmail: _s(biz['owner_email']),
      planName: _s(plan['name']),
      billingCycle: _s(plan['billing_cycle'], _s(j['billing_cycle'])),
      couponCode: j['coupon_code'] as String?,
      original: _s(j['original_amount'], '0.00'),
      discount: _s(j['discount_amount'], '0.00'),
      total: _s(j['total_amount'], '0.00'),
      paid: _s(j['amount_paid'], '0.00'),
      refunded: _s(j['amount_refunded'], '0.00'),
      netPaid: _s(j['net_paid'], '0.00'),
      balance: _s(j['balance_due'], '0.00'),
      symbol: _s(j['currency_symbol'], '₹'),
      issuedAt: _dt(j['issued_at']),
      dueDate: j['due_date'] as String?,
      isOverdue: j['is_overdue'] == true,
      periodStart: _dt(j['period_start']),
      periodEnd: _dt(j['period_end']),
      voidReason: _s(j['void_reason']),
      payments: _list(j['payments']).map(payment).toList(),
    );
  }
}
