import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../orders/domain/order_entities.dart';
import 'presentation/cart_cubit.dart';
import 'presentation/checkout_args.dart';
import 'presentation/pages/checkout_page.dart';
import 'presentation/pages/order_placed_page.dart';
import 'presentation/pages/pos_page.dart';
import 'presentation/picker_cubits.dart';
import 'presentation/pos_menu_cubit.dart';

void registerPosModule(GetIt sl) {
  CartCubit makeCart() => CartCubit(createOrder: sl(), updateOrder: sl());

  sl
    // The main POS cart survives page rebuilds and app backgrounding.
    ..registerLazySingleton<CartCubit>(makeCart, instanceName: 'pos-cart')
    // Edit mode gets its own instance seeded from the order being edited.
    ..registerFactory<CartCubit>(makeCart)
    ..registerFactoryParam<PosMenuCubit, String, void>(
      (branchId, _) => PosMenuCubit(
        branchId: branchId,
        getCategories: sl(),
        getItems: sl(),
        getCombos: sl(),
        getOffers: sl(),
      ),
    )
    ..registerFactoryParam<TablePickerCubit, String, Set<String>>(
      (branchId, initial) => TablePickerCubit(
        branchId: branchId,
        getTables: sl(),
        initial: initial,
      ),
    )
    ..registerFactoryParam<CustomerPickerCubit, String, void>(
      (branchId, _) =>
          CustomerPickerCubit(branchId: branchId, search: sl(), save: sl()),
    );
}

/// '/pos/checkout', '/pos/placed' and '/pos/edit' are declared before '/pos'
/// is a plain path, so there is no clash.
final List<RouteBase> posRoutes = [
  GoRoute(
    path: '/pos',
    builder: (_, s) => PosPage(
      reservationId: s.uri.queryParameters['reservationId'],
      tableId: s.uri.queryParameters['tableId'],
    ),
  ),
  GoRoute(
    path: '/pos/edit',
    builder: (_, s) => PosPage(editOrder: s.extra as Order),
  ),
  GoRoute(
    path: '/pos/checkout',
    builder: (_, s) {
      final args = s.extra as CheckoutArgs;
      return CheckoutPage(cart: args.cart, offers: args.offers);
    },
  ),
  GoRoute(
    path: '/pos/placed',
    builder: (_, s) => OrderPlacedPage(order: s.extra as Order),
    redirect: (_, s) => s.extra is Order ? null : '/',
  ),
];
