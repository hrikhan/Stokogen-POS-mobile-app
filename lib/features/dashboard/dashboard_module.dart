import 'package:get_it/get_it.dart';

import '../../core/network/dio_client.dart';
import 'data/repositories/dashboard_repository_impl.dart';
import 'domain/repositories/dashboard_repository.dart';
import 'domain/usecases/get_dashboard.dart';

void registerDashboardModule(GetIt sl) {
  sl
    ..registerLazySingleton<DashboardRepository>(
      () => DashboardRepositoryImpl(sl<DioClient>().dio),
    )
    ..registerLazySingleton(() => GetDashboard(sl()));
}
