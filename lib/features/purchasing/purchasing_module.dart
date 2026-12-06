import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import 'data/purchasing_repository_impl.dart';
import 'domain/purchasing_repository.dart';
import 'domain/usecases.dart';
import 'presentation/pages/goods_received_pages.dart';
import 'presentation/pages/payments_pages.dart';
import 'presentation/pages/purchase_orders_pages.dart';
import 'presentation/pages/recipes_pages.dart';
import 'presentation/pages/suppliers_pages.dart';

void registerPurchasingModule(GetIt sl) {
  sl
    ..registerLazySingleton<PurchasingRepository>(
      () => PurchasingRepositoryImpl(sl<DioClient>().dio),
    )
    ..registerLazySingleton(() => PurchasingUseCases(sl()));
}

/// Full-screen routes pushed above the role shell. Static segments are
/// declared before their `:id` siblings.
final List<RouteBase> purchasingRoutes = [
  GoRoute(
    path: '/purchasing/suppliers',
    builder: (_, _) => const SuppliersPage(),
  ),
  GoRoute(
    path: '/purchasing/suppliers/new',
    builder: (_, _) => const SupplierFormPage(),
  ),
  GoRoute(
    path: '/purchasing/suppliers/:id',
    builder: (_, s) => SupplierDetailPage(id: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/purchasing/orders',
    builder: (_, s) =>
        PurchaseOrdersPage(supplierId: s.uri.queryParameters['supplier_id']),
  ),
  GoRoute(
    path: '/purchasing/orders/new',
    builder: (_, _) => const PurchaseOrderFormPage(),
  ),
  GoRoute(
    path: '/purchasing/orders/:id',
    builder: (_, s) => PurchaseOrderDetailPage(id: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/purchasing/orders/:id/edit',
    builder: (_, s) => PurchaseOrderFormPage(editId: s.pathParameters['id']),
  ),
  GoRoute(
    path: '/purchasing/orders/:id/receive',
    builder: (_, s) => ReceiveGoodsPage(purchaseId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/purchasing/receive',
    builder: (_, _) => const ReceivePickerPage(),
  ),
  GoRoute(
    path: '/purchasing/grn',
    builder: (_, _) => const GoodsReceivedPage(),
  ),
  GoRoute(
    path: '/purchasing/grn/:id',
    builder: (_, s) => GrnDetailPage(id: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/purchasing/payments',
    builder: (_, s) =>
        SupplierPaymentsPage(supplierId: s.uri.queryParameters['supplier_id']),
  ),
  GoRoute(
    path: '/purchasing/payments/new',
    builder: (_, s) => paymentFormFromQuery(s),
  ),
  GoRoute(path: '/purchasing/recipes', builder: (_, _) => const RecipesPage()),
  GoRoute(
    path: '/purchasing/recipes/:menuItemId',
    builder: (_, s) => RecipeEditorPage(
      menuItemId: s.pathParameters['menuItemId']!,
      name: s.uri.queryParameters['name'],
    ),
  ),
];
