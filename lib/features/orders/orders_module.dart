import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import '../../core/realtime/realtime_service.dart';
import 'data/order_remote_data_source.dart';
import 'data/order_repository_impl.dart';
import 'domain/order_repository.dart';
import 'domain/order_usecases.dart';
import 'presentation/order_detail_cubit.dart';
import 'presentation/orders_cubit.dart';
import 'presentation/pages/order_detail_page.dart';
import 'presentation/pages/payment_page.dart';
import 'presentation/pages/receipt_page.dart';
import 'presentation/payment_cubit.dart';
import 'presentation/receipt_cubit.dart';

void registerOrdersModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => OrderRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<OrderRepository>(() => OrderRepositoryImpl(sl()))
    ..registerLazySingleton(() => GetOrders(sl()))
    ..registerLazySingleton(() => GetOrder(sl()))
    // CreateOrder is also used by the POS feature.
    ..registerLazySingleton(() => CreateOrder(sl()))
    ..registerLazySingleton(() => UpdateOrder(sl()))
    ..registerLazySingleton(() => DeleteOrder(sl()))
    ..registerLazySingleton(() => ReleaseOrderTables(sl()))
    ..registerLazySingleton(() => GetReceipt(sl()))
    ..registerLazySingleton(() => EmailReceipt(sl()))
    ..registerLazySingleton(() => AddPayment(sl()))
    ..registerLazySingleton(() => RefundPayment(sl()))
    ..registerFactoryParam<OrdersCubit, String, void>(
      (branchId, _) => OrdersCubit(
        branchId: branchId,
        getOrders: sl(),
        realtime: sl<RealtimeService>(),
      ),
    )
    ..registerFactoryParam<OrderDetailCubit, String, void>(
      (id, _) => OrderDetailCubit(
        orderId: id,
        getOrder: sl(),
        deleteOrder: sl(),
        releaseTables: sl(),
        refundPayment: sl(),
        emailReceipt: sl(),
        realtime: sl<RealtimeService>(),
      ),
    )
    ..registerFactoryParam<PaymentCubit, String, void>(
      (id, _) => PaymentCubit(
        orderId: id,
        getOrder: sl(),
        getSettings: sl(),
        addPayment: sl(),
      ),
    )
    ..registerFactoryParam<ReceiptCubit, String, void>(
      (id, _) =>
          ReceiptCubit(orderId: id, getReceipt: sl(), emailReceipt: sl()),
    );
}

/// `/orders/:id/...` routes are declared before nothing else uses `/orders`.
final List<RouteBase> ordersRoutes = [
  GoRoute(
    path: '/orders/:id',
    builder: (_, s) => OrderDetailPage(orderId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/orders/:id/pay',
    builder: (_, s) => PaymentPage(orderId: s.pathParameters['id']!),
  ),
  GoRoute(
    path: '/orders/:id/receipt',
    builder: (_, s) => ReceiptPage(orderId: s.pathParameters['id']!),
  ),
];
