import '../../auth/domain/entities/user.dart';

/// Admin, manager and cashier can manage customers (when not read-only).
bool canManageCustomers(User? u) =>
    u != null &&
    !u.isReadOnly &&
    (u.role == UserRole.businessAdmin ||
        u.role == UserRole.manager ||
        u.role == UserRole.cashier);

/// Only admin/manager may adjust loyalty points.
bool canAdjustLoyalty(User? u) =>
    u != null &&
    !u.isReadOnly &&
    (u.role == UserRole.businessAdmin || u.role == UserRole.manager);
