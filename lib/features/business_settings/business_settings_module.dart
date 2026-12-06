import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import 'data/datasources/settings_remote_data_sources.dart';
import 'data/repositories/settings_repositories_impl.dart';
import 'domain/repositories/settings_repositories.dart';
import 'domain/usecases/settings_usecases.dart';
import 'presentation/pages/billing_page.dart';
import 'presentation/pages/branches_page.dart';
import 'presentation/pages/business_profile_page.dart';
import 'presentation/pages/loyalty_page.dart';
import 'presentation/pages/request_plan_page.dart';

void registerBusinessSettingsModule(GetIt sl) {
  final dio = sl<DioClient>().dio;
  sl
    // data sources
    ..registerLazySingleton(() => BusinessRemoteDataSource(dio))
    ..registerLazySingleton(() => BranchAdminRemoteDataSource(dio))
    ..registerLazySingleton(() => LoyaltyRemoteDataSource(dio))
    ..registerLazySingleton(() => BillingRemoteDataSource(dio))
    // repositories
    ..registerLazySingleton<BusinessRepository>(
      () => BusinessRepositoryImpl(sl()),
    )
    ..registerLazySingleton<BranchAdminRepository>(
      () => BranchAdminRepositoryImpl(sl()),
    )
    ..registerLazySingleton<LoyaltyRepository>(
      () => LoyaltyRepositoryImpl(sl()),
    )
    ..registerLazySingleton<BillingRepository>(
      () => BillingRepositoryImpl(sl()),
    )
    // use cases
    ..registerLazySingleton(() => GetMyBusiness(sl()))
    ..registerLazySingleton(() => UpdateMyBusiness(sl()))
    ..registerLazySingleton(() => UploadBusinessLogo(sl()))
    ..registerLazySingleton(() => GetTimeZones(sl()))
    ..registerLazySingleton(() => GetCurrencies(sl()))
    ..registerLazySingleton(() => ListBranchesAdmin(sl()))
    ..registerLazySingleton(() => CreateBranch(sl()))
    ..registerLazySingleton(() => UpdateBranch(sl()))
    ..registerLazySingleton(() => DeleteBranch(sl()))
    ..registerLazySingleton(() => GetLoyaltySettings(sl()))
    ..registerLazySingleton(() => UpdateLoyaltySettings(sl()))
    ..registerLazySingleton(() => GetCurrentSubscription(sl()))
    ..registerLazySingleton(() => GetPlanUsage(sl()))
    ..registerLazySingleton(() => GetMyInvoices(sl()))
    ..registerLazySingleton(() => GetPlans(sl()))
    ..registerLazySingleton(() => RequestPlan(sl()))
    ..registerLazySingleton(() => CancelPlanRequest(sl()))
    ..registerLazySingleton(() => ValidateCoupon(sl()))
    ..registerLazySingleton(() => GetPaymentInfo(sl()));
}

/// Secondary routes pushed above the role shell.
final businessSettingsRoutes = <RouteBase>[
  GoRoute(
    path: '/settings/profile',
    builder: (_, _) => const BusinessProfilePage(),
  ),
  GoRoute(path: '/settings/branches', builder: (_, _) => const BranchesPage()),
  GoRoute(path: '/settings/loyalty', builder: (_, _) => const LoyaltyPage()),
  GoRoute(path: '/settings/billing', builder: (_, _) => const BillingPage()),
  GoRoute(
    path: '/settings/billing/request-plan',
    builder: (_, _) => const RequestPlanPage(),
  ),
];
