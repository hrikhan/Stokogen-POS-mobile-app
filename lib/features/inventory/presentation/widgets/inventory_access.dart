import '../../../auth/domain/entities/user.dart';

/// Who can do what in inventory (API reference: roles per endpoint).
class InventoryAccess {
  const InventoryAccess(this.user);
  final User user;

  static const _catalogRoles = {
    UserRole.businessAdmin,
    UserRole.manager,
    UserRole.inventoryManager,
  };
  static const _opsRoles = {..._catalogRoles, UserRole.warehouseIncharge};
  static const _warehouseRoles = {UserRole.businessAdmin, UserRole.manager};

  bool get canView => _opsRoles.contains(user.role);

  /// Units, categories, ingredients: not warehouse incharge. Blocked when read-only.
  bool get canManageCatalog =>
      _catalogRoles.contains(user.role) && !user.isReadOnly;

  /// Adjustments, wastage, consumption, transfers.
  bool get canOperate => _opsRoles.contains(user.role) && !user.isReadOnly;

  bool get canManageWarehouses =>
      _warehouseRoles.contains(user.role) && !user.isReadOnly;
}
