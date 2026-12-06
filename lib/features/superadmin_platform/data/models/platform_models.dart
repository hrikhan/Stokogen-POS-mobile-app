import '../../../../core/network/paginated.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/entities/coupon.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/platform_admin.dart';

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;
int? _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');
String _str(Object? v) => v == null ? '' : '$v';
List<int> _ints(Object? v) =>
    v is List ? v.map((e) => _int(e) ?? 0).toList() : const [];

/// JSON <-> entity mapping for the platform administration feature.
class PlatformModels {
  const PlatformModels._();

  // ---- plans
  static PlanLimit limit(JsonMap j) => PlanLimit(
    id: _str(j['id']),
    code: _str(j['code']),
    label: _str(j['label']).isEmpty ? _str(j['code']) : _str(j['label']),
    limitValue: _int(j['limit_value']),
    isUnlimited: j['is_unlimited'] == true || j['limit_value'] == null,
  );

  static Plan plan(JsonMap j) => Plan(
    id: _str(j['id']),
    name: _str(j['name']),
    billingCycle: _str(j['billing_cycle']).isEmpty
        ? 'monthly'
        : _str(j['billing_cycle']),
    description: _str(j['description']),
    price: _str(j['price']),
    planOrderId: _int(j['plan_order_id']) ?? 0,
    limits: (j['limits'] as List? ?? const [])
        .cast<JsonMap>()
        .map(limit)
        .toList(),
  );

  static JsonMap planBody(PlanDraft d) => {
    'name': d.name,
    'billing_cycle': d.billingCycle,
    'description': d.description,
    'price': d.price,
    'plan_order_id': d.planOrderId,
  };

  static CodeLabel codeLabel(JsonMap j) =>
      CodeLabel(_str(j['code']), _str(j['label']));

  // ---- coupons
  static Coupon coupon(JsonMap j) => Coupon(
    id: _str(j['id']),
    code: _str(j['code']),
    description: _str(j['description']),
    discountType: _str(j['discount_type']),
    discountValue: _str(j['discount_value']),
    plans: (j['plans'] as List? ?? const [])
        .cast<JsonMap>()
        .map((p) => PlanRef(_str(p['id']), _str(p['name'])))
        .toList(),
    appliesToAllPlans: j['applies_to_all_plans'] == true,
    validFrom: _date(j['valid_from']),
    validUntil: _date(j['valid_until']),
    usageLimit: _int(j['usage_limit']),
    usedCount: _int(j['used_count']) ?? 0,
    isActive: j['is_active'] != false,
  );

  /// On update, null dates / limit are sent explicitly so they can be cleared.
  static JsonMap couponBody(CouponDraft d, {required bool forUpdate}) => {
    'code': d.code,
    'description': d.description,
    'discount_type': d.discountType,
    'discount_value': d.discountValue,
    'plan_ids': d.planIds,
    'is_active': d.isActive,
    if (forUpdate || d.validFrom != null)
      'valid_from': d.validFrom?.toUtc().toIso8601String(),
    if (forUpdate || d.validUntil != null)
      'valid_until': d.validUntil?.toUtc().toIso8601String(),
    if (forUpdate || d.usageLimit != null) 'usage_limit': d.usageLimit,
  };

  static CouponValidation validation(JsonMap j) {
    final coupon = (j['coupon'] as Map?) ?? const {};
    final plan = (j['plan'] as Map?) ?? const {};
    return CouponValidation(
      couponCode: _str(coupon['code']),
      planName: _str(plan['name']),
      discountAmount: _str(j['discount_amount']),
      finalPrice: _str(j['final_price']),
    );
  }

  // ---- announcements
  static LiveAnnouncement live(JsonMap j) => LiveAnnouncement(
    id: _str(j['id']),
    title: _str(j['title']),
    message: _str(j['message']),
    level: AnnouncementLevel.fromApi(j['level'] as String?),
    startsAt: _date(j['starts_at']),
    endsAt: _date(j['ends_at']),
  );

  static Announcement announcement(JsonMap j) => Announcement(
    id: _str(j['id']),
    title: _str(j['title']),
    message: _str(j['message']),
    level: AnnouncementLevel.fromApi(j['level'] as String?),
    audienceAll: _str(j['audience']) != 'SELECTED',
    businessIds: (j['business_ids'] as List? ?? const [])
        .map((e) => '$e')
        .toList(),
    startsAt: _date(j['starts_at']),
    endsAt: _date(j['ends_at']),
    isLive: j['is_live'] == true,
    sendEmail: j['send_email'] == true,
    emailedAt: _date(j['emailed_at']),
  );

  static JsonMap announcementBody(
    AnnouncementDraft d, {
    required bool forUpdate,
  }) => {
    'title': d.title,
    'message': d.message,
    'level': d.level.api,
    'audience': d.audienceAll ? 'ALL' : 'SELECTED',
    'business_ids': d.audienceAll ? <String>[] : d.businessIds,
    'send_email': d.sendEmail,
    if (forUpdate || d.startsAt != null)
      'starts_at': d.startsAt?.toUtc().toIso8601String(),
    if (forUpdate || d.endsAt != null)
      'ends_at': d.endsAt?.toUtc().toIso8601String(),
  };

  // ---- audit / super admins / settings
  static AuditEntry audit(JsonMap j) {
    final business = j['business'];
    return AuditEntry(
      id: _str(j['id']),
      action: _str(j['action']),
      actionDisplay: _str(j['action_display']).isEmpty
          ? _str(j['action'])
          : _str(j['action_display']),
      summary: _str(j['summary']),
      actorEmail: _str(j['actor_email']),
      businessName: business is Map ? _str(business['name']) : null,
      targetType: j['target_type'] as String?,
      details: ((j['details'] as Map?) ?? const {}).cast<String, Object?>(),
      createdAt: _date(j['created_at']),
    );
  }

  static SuperAdminAccount superAdmin(JsonMap j) => SuperAdminAccount(
    id: _str(j['id']),
    email: _str(j['email']),
    isActive: j['is_active'] != false,
    lastLogin: _date(j['last_login']),
    dateJoined: _date(j['date_joined']),
  );

  static PlatformSettings settings(JsonMap j) {
    final eff = (j['effective'] as Map?)?.cast<String, dynamic>() ?? const {};
    final currency = (j['currency'] as Map?) ?? const {};
    final updatedBy = j['updated_by'];
    return PlatformSettings(
      trialDefaultDays: _int(j['trial_default_days']),
      trialMaxDays: _int(j['trial_max_days']),
      graceDays: _int(j['grace_days']),
      reminderDays: _str(j['reminder_days']),
      invoiceDueDays: _int(j['invoice_due_days']),
      invoiceReminderDays: _str(j['invoice_reminder_days']),
      companyName: _str(j['company_name']),
      companyAddress: _str(j['company_address']),
      companyEmail: _str(j['company_email']),
      companyPhone: _str(j['company_phone']),
      taxId: _str(j['tax_id']),
      paymentInstructions: _str(j['payment_instructions']),
      currencySymbol: _str(currency['symbol']).isEmpty
          ? '₹'
          : _str(currency['symbol']),
      effective: EffectiveSettings(
        trialDefaultDays: _int(eff['trial_default_days']) ?? 0,
        trialMaxDays: _int(eff['trial_max_days']) ?? 0,
        graceDays: _int(eff['grace_days']) ?? 0,
        invoiceDueDays: _int(eff['invoice_due_days']) ?? 0,
        reminderDays: _ints(eff['reminder_days']),
        invoiceReminderDays: _ints(eff['invoice_reminder_days']),
      ),
      updatedByEmail: updatedBy is Map ? _str(updatedBy['email']) : null,
      updatedAt: _date(j['updated_at']),
    );
  }
}
