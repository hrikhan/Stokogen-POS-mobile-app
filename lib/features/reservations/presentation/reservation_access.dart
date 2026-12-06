import '../../auth/domain/entities/user.dart';

/// Admin, manager and cashier can view and manage reservations;
/// writes are blocked when the subscription is read-only.
bool canViewReservations(User? u) =>
    u != null &&
    (u.role == UserRole.businessAdmin ||
        u.role == UserRole.manager ||
        u.role == UserRole.cashier);

bool canManageReservations(User? u) =>
    u != null && canViewReservations(u) && !u.isReadOnly;
