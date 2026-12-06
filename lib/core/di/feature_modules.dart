import 'package:get_it/get_it.dart';
import '../../features/orders/orders_module.dart';
import '../../features/pos/pos_module.dart';
import '../../features/reservations/reservations_module.dart';

import '../../features/staff/staff_module.dart';

import '../../features/business_settings/business_settings_module.dart';
import '../../features/dashboard/dashboard_module.dart';
import '../../features/reports/reports_module.dart';

import '../../features/superadmin_billing/superadmin_billing_module.dart';

import '../../features/superadmin_platform/superadmin_platform_module.dart';

import '../../features/customers/customers_module.dart';
import '../../features/menu/menu_module.dart';
import '../../features/tables/tables_module.dart';
import '../../features/purchasing/purchasing_module.dart';

import '../../features/attendance/attendance_module.dart';
import '../../features/kitchen/kitchen_module.dart';
import '../../features/inventory/inventory_module.dart';

/// Each feature exposes `registerXModule(GetIt sl)`; add one call per feature.
/// FEATURE-ANCHOR (keep imports sorted, one registration per line)
void registerFeatureModules(GetIt sl) {
  registerOrdersModule(sl);
  registerPosModule(sl);
  registerReservationsModule(sl);
  registerStaffModule(sl);
  registerReportsModule(sl);
  registerDashboardModule(sl);
  registerBusinessSettingsModule(sl);
  registerSuperadminBillingModule(sl);
  registerSuperadminPlatformModule(sl);
  registerMenuModule(sl);
  registerTablesModule(sl);
  registerCustomersModule(sl);
  registerPurchasingModule(sl);
  registerAttendanceModule(sl);
  registerKitchenModule(sl);
  registerInventoryModule(sl);
}
