import 'package:get_it/get_it.dart';

import '../../core/network/dio_client.dart';
import 'data/datasources/kitchen_remote_data_source.dart';
import 'data/repositories/kitchen_repository_impl.dart';
import 'domain/repositories/kitchen_repository.dart';
import 'domain/usecases/kitchen_usecases.dart';
import 'presentation/bloc/kitchen_bloc.dart';

void registerKitchenModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => KitchenRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<KitchenRepository>(
      () => KitchenRepositoryImpl(sl()),
    )
    ..registerLazySingleton(() => GetKitchenTicketsUseCase(sl()))
    ..registerLazySingleton(() => GetKitchenStatsUseCase(sl()))
    ..registerLazySingleton(() => TicketActionUseCase(sl()))
    ..registerLazySingleton(() => ItemActionUseCase(sl()))
    ..registerLazySingleton(() => SetTicketPriorityUseCase(sl()))
    ..registerLazySingleton(() => AssignTicketStaffUseCase(sl()))
    ..registerFactory(
      () => KitchenBloc(
        getTickets: sl(),
        getStats: sl(),
        ticketAction: sl(),
        itemAction: sl(),
        setPriority: sl(),
        assignStaff: sl(),
        realtime: sl(),
      ),
    );
}
