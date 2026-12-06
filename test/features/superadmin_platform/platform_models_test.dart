import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/features/superadmin_platform/data/models/platform_models.dart';
import 'package:stokogen_mobile/features/superadmin_platform/domain/entities/announcement.dart';
import 'package:stokogen_mobile/features/superadmin_platform/domain/entities/coupon.dart';

void main() {
  test('plan maps limits incl. unlimited (null value)', () {
    final p = PlatformModels.plan({
      'id': 'p1',
      'name': 'Trail',
      'billing_cycle': 'monthly',
      'description': 'Free Plan',
      'price': '0.00',
      'plan_order_id': 1,
      'limits': [
        {
          'id': 'l1',
          'code': 'branches',
          'label': 'Branches',
          'limit_value': 1,
          'is_unlimited': false,
        },
        {
          'id': 'l2',
          'code': 'customers',
          'label': 'Customers',
          'limit_value': null,
          'is_unlimited': true,
        },
      ],
    });
    expect(p.limits.first.limitValue, 1);
    expect(p.limits.last.isUnlimited, isTrue);
    expect(p.limits.last.limitValue, isNull);
  });

  test('coupon body omits null dates on create but clears them on update', () {
    const draft = CouponDraft(
      code: 'SAVE10',
      description: '',
      discountType: 'percentage',
      discountValue: '10',
      planIds: [],
      isActive: true,
    );
    final create = PlatformModels.couponBody(draft, forUpdate: false);
    final update = PlatformModels.couponBody(draft, forUpdate: true);
    expect(create.containsKey('valid_from'), isFalse);
    expect(create.containsKey('usage_limit'), isFalse);
    expect(update['valid_from'], isNull);
    expect(update.containsKey('usage_limit'), isTrue);
  });

  test('announcement body sends no business ids for ALL audience', () {
    const draft = AnnouncementDraft(
      title: 't',
      message: 'm',
      level: AnnouncementLevel.critical,
      audienceAll: true,
      businessIds: ['b1'],
      sendEmail: false,
    );
    final body = PlatformModels.announcementBody(draft, forUpdate: false);
    expect(body['audience'], 'ALL');
    expect(body['level'], 'CRITICAL');
    expect(body['business_ids'], isEmpty);
  });

  test('audit entry reads business name and details', () {
    final e = PlatformModels.audit({
      'id': 'a',
      'action': 'TRIAL_GRANTED',
      'action_display': 'Trial granted',
      'summary': 's',
      'actor_email': 'x@y.z',
      'business': {'id': 'b', 'name': 'Demo Shop'},
      'details': {'days': 30},
      'created_at': '2026-12-04T18:30:19.094611Z',
    });
    expect(e.businessName, 'Demo Shop');
    expect(e.details['days'], 30);
    expect(e.createdAt, isNotNull);
  });

  test('settings map effective values and null overrides', () {
    final s = PlatformModels.settings({
      'trial_default_days': null,
      'grace_days': 5,
      'reminder_days': '',
      'currency': {'symbol': '₹'},
      'effective': {
        'trial_default_days': 14,
        'trial_max_days': 90,
        'grace_days': 5,
        'invoice_due_days': 7,
        'reminder_days': [7, 3, 1],
        'invoice_reminder_days': [3, 0, -3, -7],
      },
    });
    expect(s.trialDefaultDays, isNull);
    expect(s.graceDays, 5);
    expect(s.effective.invoiceReminderDays, [3, 0, -3, -7]);
  });
}
