import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/features/superadmin_billing/data/models/parsers.dart';
import 'package:stokogen_mobile/features/superadmin_billing/domain/entities/invoice.dart';

void main() {
  test('revenue parses money as strings and nullable growth', () {
    final r = BillingParsers.revenue({
      'currency': {'code': 'INR', 'symbol': '₹'},
      'period': {'date_from': '2026-11-01', 'date_to': '2026-11-17'},
      'income': {
        'gross': '28288.20',
        'refunds': '990.00',
        'net': '27298.20',
        'payments_count': 4,
      },
      'previous_period': {'net': '0.00'},
      'growth_percent': null,
      'all_time': {'net': '27298.20'},
      'mrr': '3498.00',
      'arr': '41976.00',
      'paying_businesses': 2,
      'arpa': '1749.00',
      'outstanding': {
        'amount': '10.00',
        'invoices': 1,
        'overdue_amount': '0.00',
        'overdue_invoices': 0,
      },
      'upcoming_renewals': {
        'count': 1,
        'expected_amount': '2499.00',
        'items': [
          {
            'business_id': 'b1',
            'business_name': 'Spice Route',
            'plan_name': 'Business',
            'billing_cycle': 'monthly',
            'end_date': '2026-12-16T19:14:34Z',
            'expected_amount': '2499.00',
          },
        ],
      },
      'by_plan': [
        {'plan_name': 'Business', 'billing_cycle': 'yearly', 'net': '24000.00'},
      ],
      'by_method': [
        {'method': 'UPI', 'method_display': 'UPI', 'net': '3298.20'},
      ],
      'monthly': [
        {
          'month': '2026-11',
          'gross': '28288.20',
          'refunds': '990.00',
          'net': '27298.20',
        },
      ],
    });
    expect(r.net, '27298.20');
    expect(r.growthPercent, isNull);
    expect(r.paymentsCount, 4);
    expect(r.renewals.single.businessName, 'Spice Route');
    expect(r.byPlan.single.label, 'Business · yearly');
    expect(r.monthly.single.month, '2026-11');
    expect(r.currencySymbol, '₹');
  });

  test('overview tolerates empty lists and null rates', () {
    final o = BillingParsers.overview({
      'period': {'date_from': '2026-12-01', 'date_to': '2026-12-07'},
      'businesses': {'total': 2, 'active_paid': 0, 'trial': 2},
      'signups': {
        'in_period': 0,
        'monthly': [
          {'month': '2026-11', 'count': 2},
        ],
      },
      'trials': {
        'started': 1,
        'converted': 0,
        'still_running': 1,
        'conversion_rate': null,
      },
      'churn': {'churned': 0, 'churn_rate': null},
      'movements': {},
      'plan_distribution': [
        {
          'plan_name': 'Trail',
          'billing_cycle': 'monthly',
          'paying': 0,
          'trial': 2,
        },
      ],
      'at_risk': {
        'expiring_soon': [],
        'in_grace': [],
        'inactive': [
          {
            'business_id': 'x',
            'business_name': 'The Mehfil',
            'last_order_at': null,
          },
        ],
        'inactive_days': 14,
      },
      'upsell': [
        {
          'business_id': 'y',
          'business_name': 'Y',
          'plan_name': 'Starter',
          'limits': [
            {'label': 'Branches', 'used': 2, 'limit': 2},
          ],
        },
      ],
    });
    expect(o.counts.trial, 2);
    expect(o.trialConversionRate, isNull);
    expect(o.inactive.single.date, isNull);
    expect(o.signupsMonthly.single.value, 2);
    expect(o.upsell.single.limits.single, 'Branches 2/2');
  });

  test('business list item reads status and plan', () {
    final b = BillingParsers.business({
      'id': 'c8bf',
      'name': 'Demo Shop',
      'email': 'a@b.com',
      'phone_number': '+880',
      'contact_person': 'X',
      'currency': 'BDT',
      'subscription_status': 'active',
      'is_active': true,
      'subscription': {
        'is_trial': true,
        'end_date': '2026-12-20T00:00:00Z',
        'plan': {'name': 'Trail'},
      },
    });
    expect(b.subscriptionStatus, 'active');
    expect(b.isTrial, isTrue);
    expect(b.planName, 'Trail');
  });

  test('business without subscription is "none"', () {
    final b = BillingParsers.business({
      'id': '1',
      'name': 'N',
      'subscription': null,
    });
    expect(b.subscriptionStatus, 'none');
    expect(b.planName, isNull);
  });

  test('invoice parses payments and refunds', () {
    final i = BillingParsers.invoice({
      'id': 'i1',
      'number': 'INV-2026-00002',
      'kind': 'PLAN_REQUEST',
      'status': 'PARTIALLY_PAID',
      'business': {'id': 'b', 'name': 'Tandoor', 'owner_email': 'o@t.in'},
      'plan': {'name': 'Business', 'billing_cycle': 'yearly'},
      'total_amount': '24990.00',
      'amount_paid': '10000.00',
      'amount_refunded': '0.00',
      'net_paid': '10000.00',
      'balance_due': '14990.00',
      'currency_symbol': '₹',
      'due_date': '2026-11-24',
      'is_overdue': true,
      'payments': [
        {
          'id': 'p1',
          'kind': 'PAYMENT',
          'amount': '10000.00',
          'method': 'BANK_TRANSFER',
          'method_display': 'Bank transfer',
          'reference': 'NEFT 1',
          'paid_at': '2026-11-16T19:14:34Z',
          'note': '',
        },
        {
          'id': 'p2',
          'kind': 'REFUND',
          'amount': '990.00',
          'method': 'UPI',
          'method_display': 'UPI',
          'paid_at': null,
        },
      ],
    });
    expect(i.isPlanRequest, isTrue);
    expect(i.status, InvoiceStatus.partiallyPaid);
    expect(i.status.isOpen, isTrue);
    expect(i.payments.map((p) => p.isRefund), [false, true]);
    expect(i.balance, '14990.00');
    expect(i.isOverdue, isTrue);
  });

  test('InvoiceFilter builds API query', () {
    const f = InvoiceFilter(
      statuses: [InvoiceStatus.unpaid, InvoiceStatus.partiallyPaid],
      kind: 'PLAN_REQUEST',
      overdue: true,
      search: 'spice',
    );
    expect(f.toQuery(), {
      'status': 'UNPAID,PARTIALLY_PAID',
      'kind': 'PLAN_REQUEST',
      'overdue': 'true',
      'search': 'spice',
    });
    expect(const InvoiceFilter().toQuery(), isEmpty);
  });
}
