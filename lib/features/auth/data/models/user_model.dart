import '../../domain/entities/user.dart';

class UserModel {
  const UserModel._();

  static User fromJson(Map<String, dynamic> j) => User(
    id: j['id'] as String,
    email: (j['email'] ?? j['username'] ?? '') as String,
    role: UserRole.fromApi(j['role'] as String?),
    mustChangePassword: j['must_change_password'] == true,
    businessId: j['business_id'] as String?,
    staffId: j['staff_id'] as String?,
    branchId: j['branch_id'] as String?,
    subscription: _sub(j['subscription']),
  );

  static Subscription? _sub(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    return Subscription(
      status: SubscriptionStatus.values.firstWhere(
        (s) => s.name == raw['status'],
        orElse: () => SubscriptionStatus.none,
      ),
      planName: raw['plan_name'] as String?,
      readOnly: raw['read_only'] == true,
      daysLeft: (raw['days_left'] as num?)?.toInt(),
      suspensionReason: raw['suspension_reason'] as String?,
    );
  }
}
