import 'package:get_it/get_it.dart';

import '../../core/network/dio_client.dart';
import 'data/datasources/reports_remote_data_source.dart';
import 'data/repositories/reports_repository_impl.dart';
import 'domain/repositories/reports_repository.dart';
import 'domain/usecases/report_usecases.dart';

void registerReportsModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => ReportsRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<ReportsRepository>(
      () => ReportsRepositoryImpl(sl()),
    )
    ..registerLazySingleton(() => GetSalesReport(sl()))
    ..registerLazySingleton(() => GetPaymentsReport(sl()))
    ..registerLazySingleton(() => GetTopItemsReport(sl()))
    ..registerLazySingleton(() => GetInventoryReport(sl()))
    ..registerLazySingleton(() => GetPurchasesReport(sl()));
}
