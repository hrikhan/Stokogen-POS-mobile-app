import 'package:equatable/equatable.dart';

enum UserRole {
  superAdmin,
  businessAdmin,
  manager,
  cashier,
  waiter,
  kitchen,
  inventoryManager,
  warehouseIncharge;

  static UserRole fromApi(String? v) => switch (v) {
    'SUPER_ADMIN' => superAdmin,
    'BUSINESS_ADMIN' => businessAdmin,
    'MANAGER' => manager,
    'CASHIER' => cashier,
    'WAITER' => waiter,
    'KITCHEN' => kitchen,
    'INVENTORY_MANAGER' => inventoryManager,
    'WAREHOUSE_INCHARGE' => warehouseIncharge,
    _ => cashier,
  };

  String get label => switch (this) {
    superAdmin => 'Super Admin',
    businessAdmin => 'Business Admin',
    manager => 'Manager',
    cashier => 'Cashier',
    waiter => 'Waiter',
    kitchen => 'Kitchen',
    inventoryManager => 'Inventory Manager',
    warehouseIncharge => 'Warehouse Incharge',
  };
}

enum SubscriptionStatus { active, grace, expired, suspended, none }

class Subscription extends Equatable {
  const Subscription({
    required this.status,
    required this.planName,
    required this.readOnly,
    this.daysLeft,
    this.suspensionReason,
  });

  final SubscriptionStatus status;
  final String? planName;
  final bool readOnly;
  final int? daysLeft;
  final String? suspensionReason;

  @override
  List<Object?> get props => [
    status,
    planName,
    readOnly,
    daysLeft,
    suspensionReason,
  ];
}

class User extends Equatable {
  const User({
    required this.id,
    required this.email,
    required this.role,
    required this.mustChangePassword,
    this.businessId,
    this.staffId,
    this.branchId,
    this.subscription,
  });

  final String id;
  final String email;
  final UserRole role;
  final bool mustChangePassword;
  final String? businessId;
  final String? staffId;
  final String? branchId;
  final Subscription? subscription;

  bool get isReadOnly => subscription?.readOnly ?? false;

  @override
  List<Object?> get props => [
    id,
    email,
    role,
    mustChangePassword,
    businessId,
    staffId,
    branchId,
    subscription,
  ];
}
