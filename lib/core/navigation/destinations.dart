import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/domain/entities/user.dart';

/// Every bottom-nav destination in the app. Role -> tabs is in [destinationsFor];
/// the page for each is registered in `destination_pages.dart`.
enum AppDestination {
  income('Income', LucideIcons.trendingUp),
  businesses('Businesses', LucideIcons.building2),
  invoices('Invoices', LucideIcons.receipt),
  customersOverview('Customers', LucideIcons.users),
  dashboard('Dashboard', LucideIcons.layoutDashboard),
  orders('Orders', LucideIcons.clipboardList),
  tables('Tables', LucideIcons.armchair),
  reports('Reports', LucideIcons.chartColumn),
  pos('POS', LucideIcons.shoppingCart),
  kitchen('Kitchen', LucideIcons.chefHat),
  inventory('Inventory', LucideIcons.package),
  reservations('Bookings', LucideIcons.calendarClock),
  stock('Stock', LucideIcons.warehouse),
  purchaseOrders('Purchases', LucideIcons.fileText),
  suppliers('Suppliers', LucideIcons.truck),
  goodsReceived('Received', LucideIcons.packageCheck),
  transfers('Transfers', LucideIcons.arrowLeftRight),
  myShift('My shift', LucideIcons.clock),
  more('More', LucideIcons.menu);

  const AppDestination(this.label, this.icon);
  final String label;
  final IconData icon;
}

List<AppDestination> destinationsFor(UserRole role) {
  const d = AppDestination.values;
  return switch (role) {
    UserRole.superAdmin => [d[0], d[1], d[2], d[3], AppDestination.more],
    UserRole.businessAdmin => [
      AppDestination.dashboard,
      AppDestination.orders,
      AppDestination.tables,
      AppDestination.reports,
      AppDestination.more,
    ],
    UserRole.manager => [
      AppDestination.dashboard,
      AppDestination.pos,
      AppDestination.kitchen,
      AppDestination.inventory,
      AppDestination.more,
    ],
    UserRole.cashier => [
      AppDestination.pos,
      AppDestination.orders,
      AppDestination.tables,
      AppDestination.reservations,
      AppDestination.more,
    ],
    UserRole.kitchen => [
      AppDestination.kitchen,
      AppDestination.myShift,
      AppDestination.more,
    ],
    UserRole.inventoryManager => [
      AppDestination.stock,
      AppDestination.purchaseOrders,
      AppDestination.suppliers,
      AppDestination.myShift,
      AppDestination.more,
    ],
    UserRole.warehouseIncharge => [
      AppDestination.stock,
      AppDestination.goodsReceived,
      AppDestination.transfers,
      AppDestination.myShift,
      AppDestination.more,
    ],
    UserRole.waiter => [AppDestination.myShift, AppDestination.more],
  };
}

/// Roles whose accounts may open the realtime WebSocket.
bool canUseRealtime(UserRole r) => const {
  UserRole.businessAdmin,
  UserRole.manager,
  UserRole.cashier,
  UserRole.kitchen,
  UserRole.superAdmin,
}.contains(r);

/// Roles that can see /api/branches/ (waiter cannot).
bool canListBranches(UserRole r) => r != UserRole.waiter;
