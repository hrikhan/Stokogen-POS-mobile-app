import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'domain/entities/inventory_entities.dart';
import 'presentation/pages/inventory_lists.dart';
import 'presentation/pages/stock_page.dart';
import 'presentation/pages/transfers_pages.dart';
import 'presentation/widgets/inventory_forms.dart';

/// Full-screen inventory routes pushed above the role shell.
final List<RouteBase> inventoryRoutes = [
  GoRoute(
    path: '/inventory/stock-detail',
    builder: (_, state) => StockDetailPage(item: state.extra! as StockItem),
  ),
  GoRoute(path: '/inventory/stock', builder: (_, _) => const StockPage()),
  GoRoute(
    path: '/inventory/ingredients',
    builder: (_, _) => const IngredientsPage(),
  ),
  GoRoute(path: '/inventory/units', builder: (_, _) => const UnitsPage()),
  GoRoute(
    path: '/inventory/categories',
    builder: (_, _) => const CategoriesPage(),
  ),
  GoRoute(
    path: '/inventory/adjustments',
    builder: (_, _) => const AdjustmentsPage(),
  ),
  GoRoute(
    path: '/inventory/wastage',
    builder: (_, _) => const UsageListPage(kind: UsageKind.wastage),
  ),
  GoRoute(
    path: '/inventory/consumptions',
    builder: (_, _) => const UsageListPage(kind: UsageKind.consumption),
  ),
  GoRoute(
    path: '/inventory/movements',
    builder: (_, _) => const MovementsPage(),
  ),
  GoRoute(
    path: '/inventory/warehouses',
    builder: (_, _) => const WarehousesPage(),
  ),
  GoRoute(
    path: '/inventory/transfers',
    builder: (_, _) => const TransfersPage(),
  ),
  GoRoute(
    path: '/inventory/transfers/new',
    builder: (_, _) => const TransferFormPage(),
  ),
];

/// Bottom-nav roots.
Widget buildStockDestination() => const StockPage();
Widget buildTransfersDestination() => const TransfersPage();
