import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import 'data/customer_remote_data_source.dart';
import 'data/customer_repository_impl.dart';
import 'domain/customer_entities.dart';
import 'domain/customer_repository.dart';
import 'domain/customer_usecases.dart';
import 'presentation/customer_detail_cubit.dart';
import 'presentation/customer_form_cubit.dart';
import 'presentation/customers_cubit.dart';
import 'presentation/pages/customer_detail_page.dart';
import 'presentation/pages/customer_form_page.dart';
import 'presentation/pages/customers_page.dart';

void registerCustomersModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => CustomerRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<CustomerRepository>(
      () => CustomerRepositoryImpl(sl()),
    )
    // SearchCustomers is also used by POS to attach a customer to an order.
    ..registerLazySingleton(() => SearchCustomers(sl()))
    ..registerLazySingleton(() => GetCustomer(sl()))
    ..registerLazySingleton(() => SaveCustomer(sl()))
    ..registerLazySingleton(() => DeleteCustomer(sl()))
    ..registerLazySingleton(() => GetLoyaltySettings(sl()))
    ..registerLazySingleton(() => GetLoyaltyTransactions(sl()))
    ..registerLazySingleton(() => AdjustLoyaltyPoints(sl()))
    ..registerFactoryParam<CustomersCubit, String, void>(
      (branchId, _) => CustomersCubit(branchId: branchId, search: sl()),
    )
    ..registerFactoryParam<CustomerDetailCubit, String, void>(
      (id, _) => CustomerDetailCubit(
        customerId: id,
        getCustomer: sl(),
        getSettings: sl(),
        getTransactions: sl(),
        adjust: sl(),
        deleteCustomer: sl(),
      ),
    )
    ..registerFactoryParam<CustomerFormCubit, String, void>(
      (branchId, _) => CustomerFormCubit(sl(), branchId),
    );
}

// '/customers/form' must be declared before '/customers/:id'.
final List<RouteBase> customersRoutes = [
  GoRoute(path: '/customers', builder: (_, _) => const CustomersPage()),
  GoRoute(
    path: '/customers/form',
    builder: (_, s) => CustomerFormPage(customer: s.extra as Customer?),
  ),
  GoRoute(
    path: '/customers/:id',
    builder: (_, s) => CustomerDetailPage(customerId: s.pathParameters['id']!),
  ),
];
