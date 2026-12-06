import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import '../../core/realtime/realtime_service.dart';
import 'data/table_remote_data_source.dart';
import 'data/table_repository_impl.dart';
import 'domain/table_repository.dart';
import 'domain/table_usecases.dart';
import 'presentation/table_form_cubit.dart';
import 'presentation/tables_cubit.dart';

void registerTablesModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => TableRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<TableRepository>(() => TableRepositoryImpl(sl()))
    ..registerLazySingleton(() => GetTables(sl()))
    ..registerLazySingleton(() => SaveTable(sl()))
    ..registerLazySingleton(() => DeleteTable(sl()))
    ..registerLazySingleton(() => ReleaseTable(sl()))
    ..registerFactoryParam<TablesCubit, String, void>(
      (branchId, _) => TablesCubit(
        branchId: branchId,
        getTables: sl(),
        releaseTable: sl(),
        deleteTable: sl(),
        realtime: sl<RealtimeService>(),
      ),
    )
    ..registerFactoryParam<TableFormCubit, String, void>(
      (branchId, _) => TableFormCubit(sl(), branchId),
    );
}

/// Tables is a bottom-nav destination; no extra routes.
final List<RouteBase> tablesRoutes = const [];
