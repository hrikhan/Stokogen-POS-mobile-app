import 'package:flutter/widgets.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/pos/presentation/pages/pos_page.dart';
import '../../features/reservations/presentation/pages/reservations_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/reports/presentation/pages/reports_page.dart';
import '../../features/superadmin_billing/presentation/pages/businesses_page.dart';
import '../../features/superadmin_billing/presentation/pages/customers_overview_page.dart';
import '../../features/superadmin_billing/presentation/pages/income_page.dart';
import '../../features/superadmin_billing/presentation/pages/invoices_page.dart';
import '../../features/tables/presentation/pages/tables_page.dart';
import '../../features/purchasing/presentation/pages/goods_received_pages.dart';
import '../../features/purchasing/presentation/pages/purchase_orders_pages.dart';
import '../../features/purchasing/presentation/pages/suppliers_pages.dart';
import '../../features/attendance/presentation/pages/my_shift_page.dart';
import '../../features/kitchen/presentation/pages/kitchen_page.dart';
import '../../features/inventory/inventory_routes.dart';

import '../../shared/widgets/coming_soon_page.dart';
import 'destinations.dart';

/// Registry: bottom-nav destination -> root page.
/// Each feature registers its own entry here. Unregistered = ComingSoonPage.
///
/// FEATURE-ANCHOR (add one entry per destination below, keep imports sorted)
final Map<AppDestination, WidgetBuilder> destinationPages = {
  AppDestination.orders: (_) => const OrdersPage(),
  AppDestination.pos: (_) => const PosPage(),
  AppDestination.reservations: (_) => const ReservationsPage(),
  AppDestination.dashboard: (_) => const DashboardPage(),
  AppDestination.reports: (_) => const ReportsPage(),
  AppDestination.income: (_) => const IncomePage(),
  AppDestination.customersOverview: (_) => const CustomersOverviewPage(),
  AppDestination.businesses: (_) => const BusinessesPage(),
  AppDestination.invoices: (_) => const InvoicesPage(),
  AppDestination.tables: (_) => const TablesPage(),
  AppDestination.suppliers: (_) => const SuppliersPage(),
  AppDestination.purchaseOrders: (_) => const PurchaseOrdersPage(),
  AppDestination.goodsReceived: (_) => const GoodsReceivedPage(),
  AppDestination.kitchen: (_) => const KitchenPage(),
  AppDestination.myShift: (_) => const MyShiftPage(),
  AppDestination.stock: (_) => buildStockDestination(),
  AppDestination.inventory: (_) => buildStockDestination(),
  AppDestination.transfers: (_) => buildTransfersDestination(),
  // AppDestination.pos: (_) => const PosPage(),
};

Widget buildDestination(BuildContext context, AppDestination d) =>
    (destinationPages[d] ?? (_) => ComingSoonPage(title: d.label))(context);
