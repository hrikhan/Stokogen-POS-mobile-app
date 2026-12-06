import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import '../../shared/widgets/not_found_page.dart';
import 'data/datasources/platform_remote_data_source.dart';
import 'data/repositories/platform_repositories_impl.dart';
import 'domain/entities/plan.dart';
import 'domain/repositories/platform_repositories.dart';
import 'domain/usecases/admin_usecases.dart';
import 'domain/usecases/announcement_usecases.dart';
import 'domain/usecases/coupon_usecases.dart';
import 'domain/usecases/plan_usecases.dart';
import 'presentation/bloc/list_cubits.dart';
import 'presentation/bloc/live_announcements_cubit.dart';
import 'presentation/bloc/plan_detail_cubit.dart';
import 'presentation/bloc/settings_cubit.dart';
import 'presentation/pages/announcements_admin_page.dart';
import 'presentation/pages/audit_log_page.dart';
import 'presentation/pages/coupons_page.dart';
import 'presentation/pages/plan_detail_page.dart';
import 'presentation/pages/plans_page.dart';
import 'presentation/pages/platform_settings_page.dart';
import 'presentation/pages/super_admins_page.dart';

/// Super Admin platform tools: plans & limits, coupons, announcements,
/// audit log, platform settings, super admins. Also provides the
/// [LiveAnnouncementsCubit] (banner for every role).
void registerSuperadminPlatformModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => PlatformRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<PlansRepository>(() => PlansRepositoryImpl(sl()))
    ..registerLazySingleton<CouponsRepository>(
      () => CouponsRepositoryImpl(sl()),
    )
    ..registerLazySingleton<AnnouncementsRepository>(
      () => AnnouncementsRepositoryImpl(sl()),
    )
    ..registerLazySingleton<PlatformAdminRepository>(
      () => PlatformAdminRepositoryImpl(sl()),
    )
    // plans
    ..registerLazySingleton(() => ListPlans(sl()))
    ..registerLazySingleton(() => ListAllPlans(sl()))
    ..registerLazySingleton(() => GetPlan(sl()))
    ..registerLazySingleton(() => CreatePlan(sl()))
    ..registerLazySingleton(() => UpdatePlan(sl()))
    ..registerLazySingleton(() => DeletePlan(sl()))
    ..registerLazySingleton(() => GetPlanTypes(sl()))
    ..registerLazySingleton(() => GetLimitTypes(sl()))
    ..registerLazySingleton(() => CreatePlanLimit(sl()))
    ..registerLazySingleton(() => UpdatePlanLimit(sl()))
    ..registerLazySingleton(() => DeletePlanLimit(sl()))
    // coupons
    ..registerLazySingleton(() => ListCoupons(sl()))
    ..registerLazySingleton(() => CreateCoupon(sl()))
    ..registerLazySingleton(() => UpdateCoupon(sl()))
    ..registerLazySingleton(() => DeleteCoupon(sl()))
    ..registerLazySingleton(() => ValidateCoupon(sl()))
    // announcements
    ..registerLazySingleton(() => ListAnnouncements(sl()))
    ..registerLazySingleton(() => CreateAnnouncement(sl()))
    ..registerLazySingleton(() => UpdateAnnouncement(sl()))
    ..registerLazySingleton(() => DeleteAnnouncement(sl()))
    ..registerLazySingleton(() => GetBusinessOptions(sl()))
    ..registerLazySingleton(() => GetLiveAnnouncements(sl()))
    // settings / audit / super admins
    ..registerLazySingleton(() => GetPlatformSettings(sl()))
    ..registerLazySingleton(() => UpdatePlatformSettings(sl()))
    ..registerLazySingleton(() => ListAuditLogs(sl()))
    ..registerLazySingleton(() => GetAuditActions(sl()))
    ..registerLazySingleton(() => ListSuperAdmins(sl()))
    ..registerLazySingleton(() => RegisterSuperAdmin(sl()))
    ..registerLazySingleton(() => SetSuperAdminActive(sl()))
    // presentation
    ..registerFactory(
      () => PlansCubit(
        list: sl(),
        create: sl(),
        update: sl(),
        delete: sl(),
        planTypes: sl(),
      ),
    )
    ..registerFactoryParam<PlanDetailCubit, Plan, void>(
      (plan, _) => PlanDetailCubit(
        initial: plan,
        getPlan: sl(),
        limitTypes: sl(),
        createLimit: sl(),
        updateLimit: sl(),
        deleteLimit: sl(),
      ),
    )
    ..registerFactory(
      () => CouponsCubit(
        list: sl(),
        create: sl(),
        update: sl(),
        delete: sl(),
        validate: sl(),
        plans: sl(),
      ),
    )
    ..registerFactory(
      () => AnnouncementsCubit(
        list: sl(),
        create: sl(),
        update: sl(),
        delete: sl(),
        businesses: sl(),
      ),
    )
    ..registerFactory(() => AuditLogCubit(list: sl(), actions: sl()))
    ..registerFactory(
      () => SuperAdminsCubit(list: sl(), register: sl(), setActive: sl()),
    )
    ..registerFactory(() => SettingsCubit(sl(), sl()))
    ..registerLazySingleton(() => LiveAnnouncementsCubit(sl()));
}

/// Routes pushed above the role shell (Super Admin only; the API enforces roles).
final List<RouteBase> superadminPlatformRoutes = [
  GoRoute(path: '/admin/plans', builder: (_, _) => const PlansPage()),
  GoRoute(
    path: '/admin/plans/:id',
    builder: (_, state) {
      final plan = state.extra;
      return plan is Plan ? PlanDetailPage(plan: plan) : const NotFoundPage();
    },
  ),
  GoRoute(path: '/admin/coupons', builder: (_, _) => const CouponsPage()),
  GoRoute(
    path: '/admin/announcements',
    builder: (_, _) => const AnnouncementsAdminPage(),
  ),
  GoRoute(path: '/admin/audit-log', builder: (_, _) => const AuditLogPage()),
  GoRoute(
    path: '/admin/settings',
    builder: (_, _) => const PlatformSettingsPage(),
  ),
  GoRoute(
    path: '/admin/super-admins',
    builder: (_, _) => const SuperAdminsPage(),
  ),
];
