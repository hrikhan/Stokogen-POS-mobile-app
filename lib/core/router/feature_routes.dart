import 'package:go_router/go_router.dart';
import '../../features/orders/orders_module.dart';
import '../../features/pos/pos_module.dart';
import '../../features/reservations/reservations_module.dart';

import '../../features/auth/auth_module.dart';
import '../../features/staff/staff_module.dart';

import '../../features/business_settings/business_settings_module.dart';

import '../../features/superadmin_billing/superadmin_billing_module.dart';

import '../../features/superadmin_platform/superadmin_platform_module.dart';

import '../../features/customers/customers_module.dart';
import '../../features/inventory/inventory_routes.dart';
import '../../features/menu/menu_module.dart';

import '../../features/purchasing/purchasing_module.dart';

/// Detail/secondary routes contributed by each feature (full-screen pages
/// pushed above the role shell). Each feature exports `final xRoutes = <RouteBase>[...]`.
/// FEATURE-ANCHOR (keep imports sorted, one spread per feature)
List<RouteBase> featureRoutes() => [
  ...ordersRoutes,
  ...posRoutes,
  ...reservationsRoutes,
  ...authRoutes,
  ...staffRoutes,
  ...businessSettingsRoutes,
  ...superadminBillingRoutes,
  ...superadminPlatformRoutes,
  ...menuRoutes,
  ...customersRoutes,
  ...purchasingRoutes,
  ...inventoryRoutes,
];
