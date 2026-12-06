import '../../auth/domain/entities/user.dart';

/// Admin, manager and cashier can create/modify orders and payments
/// (unless the subscription is read-only).
bool canManageOrders(User? u) =>
    u != null &&
    !u.isReadOnly &&
    (u.role == UserRole.businessAdmin ||
        u.role == UserRole.manager ||
        u.role == UserRole.cashier);
