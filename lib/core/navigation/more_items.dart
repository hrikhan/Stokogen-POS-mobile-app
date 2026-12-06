import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/entities/user.dart';

class MoreItem {
  const MoreItem(this.label, this.icon, this.route, {required this.roles});
  final String label;
  final IconData icon;

  /// A GoRouter path registered by the feature's routes.
  final String route;
  final Set<UserRole> roles;
}

const _admins = {UserRole.businessAdmin, UserRole.manager};
const _inventoryRoles = {
  UserRole.businessAdmin,
  UserRole.manager,
  UserRole.inventoryManager,
  UserRole.warehouseIncharge,
};

/// Items shown on the "More" tab (filtered by role).
/// FEATURE-ANCHOR (add one entry per module below)
final List<MoreItem> moreItems = [
  // POS is a bottom tab for cashier/manager; business admin opens it from here.
  MoreItem('POS', LucideIcons.shoppingCart, '/pos', roles: {UserRole.businessAdmin}),
  MoreItem(
    'Reservations',
    LucideIcons.calendarClock,
    '/reservations',
    roles: {..._admins},
  ),
  // --- profile (all roles) + team management (fork F2)
  MoreItem(
    'Profile',
    LucideIcons.circleUser,
    '/profile',
    roles: {...UserRole.values},
  ),
  MoreItem('Staff', LucideIcons.users, '/staff', roles: {..._admins}),
  MoreItem(
    'Shifts',
    LucideIcons.calendarClock,
    '/team/shifts',
    roles: {..._admins},
  ),
  MoreItem(
    'Attendance',
    LucideIcons.clipboardCheck,
    '/team/attendance',
    roles: {..._admins},
  ),
  // --- business settings (fork F1)
  MoreItem('Branches', LucideIcons.store, '/settings/branches', roles: _admins),
  MoreItem(
    'Business profile',
    LucideIcons.building,
    '/settings/profile',
    roles: {UserRole.businessAdmin},
  ),
  MoreItem(
    'Loyalty program',
    LucideIcons.gift,
    '/settings/loyalty',
    roles: {UserRole.businessAdmin},
  ),
  MoreItem(
    'Billing & plan',
    LucideIcons.creditCard,
    '/settings/billing',
    roles: {UserRole.businessAdmin},
  ),
  // --- super admin billing (fork C1)
  MoreItem(
    'Plan requests',
    LucideIcons.inbox,
    '/sa/plan-requests',
    roles: {UserRole.superAdmin},
  ),
  MoreItem(
    'Payments ledger',
    LucideIcons.listChecks,
    '/sa/payments',
    roles: {UserRole.superAdmin},
  ),
  // --- super admin platform (fork C2)
  MoreItem(
    'Plans',
    LucideIcons.layers,
    '/admin/plans',
    roles: {UserRole.superAdmin},
  ),
  MoreItem(
    'Coupons',
    LucideIcons.ticketPercent,
    '/admin/coupons',
    roles: {UserRole.superAdmin},
  ),
  MoreItem(
    'Announcements',
    LucideIcons.megaphone,
    '/admin/announcements',
    roles: {UserRole.superAdmin},
  ),
  MoreItem(
    'Audit log',
    LucideIcons.scrollText,
    '/admin/audit-log',
    roles: {UserRole.superAdmin},
  ),
  MoreItem(
    'Platform settings',
    LucideIcons.settings,
    '/admin/settings',
    roles: {UserRole.superAdmin},
  ),
  MoreItem(
    'Super admins',
    LucideIcons.shieldCheck,
    '/admin/super-admins',
    roles: {UserRole.superAdmin},
  ),
  MoreItem(
    'Suppliers',
    LucideIcons.truck,
    '/purchasing/suppliers',
    roles: {..._admins},
  ),
  MoreItem(
    'Purchase orders',
    LucideIcons.fileText,
    '/purchasing/orders',
    roles: {..._admins, UserRole.warehouseIncharge},
  ),
  MoreItem(
    'Goods received',
    LucideIcons.packageCheck,
    '/purchasing/grn',
    roles: {..._admins, UserRole.inventoryManager},
  ),
  MoreItem(
    'Supplier payments',
    LucideIcons.banknote,
    '/purchasing/payments',
    roles: {..._admins, UserRole.inventoryManager},
  ),
  MoreItem(
    'Recipes',
    LucideIcons.soup,
    '/purchasing/recipes',
    roles: {..._admins, UserRole.inventoryManager},
  ),
  MoreItem(
    'Menu',
    LucideIcons.utensils,
    '/menu',
    roles: {UserRole.cashier, ..._admins},
  ),
  MoreItem(
    'Customers',
    LucideIcons.users,
    '/customers',
    roles: {UserRole.cashier, ..._admins},
  ),
  // --- inventory (fork D)
  MoreItem(
    'Stock',
    LucideIcons.package,
    '/inventory/stock',
    roles: {UserRole.businessAdmin},
  ),
  MoreItem(
    'Ingredients',
    LucideIcons.carrot,
    '/inventory/ingredients',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Units',
    LucideIcons.ruler,
    '/inventory/units',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Ingredient categories',
    LucideIcons.tags,
    '/inventory/categories',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Stock adjustments',
    LucideIcons.slidersHorizontal,
    '/inventory/adjustments',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Kitchen wastage',
    LucideIcons.trash2,
    '/inventory/wastage',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Stock usage',
    LucideIcons.utensils,
    '/inventory/consumptions',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Stock movements',
    LucideIcons.history,
    '/inventory/movements',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Warehouses',
    LucideIcons.warehouse,
    '/inventory/warehouses',
    roles: _inventoryRoles,
  ),
  MoreItem(
    'Transfers',
    LucideIcons.arrowLeftRight,
    '/inventory/transfers',
    roles: {..._admins, UserRole.inventoryManager},
  ),
];

List<MoreItem> moreItemsFor(UserRole role) =>
    moreItems.where((m) => m.roles.contains(role)).toList();

// ignore: unused_element
const Set<UserRole> _unused = _admins;
// ignore: unused_element
const IconData _unusedIcon = LucideIcons.menu;
