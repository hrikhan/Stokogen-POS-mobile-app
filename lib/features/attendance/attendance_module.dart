import 'package:get_it/get_it.dart';

import '../../core/network/dio_client.dart';
import 'data/datasources/attendance_remote_data_source.dart';
import 'data/repositories/attendance_repository_impl.dart';
import 'domain/repositories/attendance_repository.dart';
import 'domain/usecases/attendance_usecases.dart';
import 'presentation/cubit/attendance_cubits.dart';

void registerAttendanceModule(GetIt sl) {
  sl
    ..registerLazySingleton(
      () => AttendanceRemoteDataSource(sl<DioClient>().dio),
    )
    ..registerLazySingleton<AttendanceRepository>(
      () => AttendanceRepositoryImpl(sl()),
    )
    ..registerLazySingleton(() => GetCurrentAttendanceUseCase(sl()))
    ..registerLazySingleton(() => ClockInUseCase(sl()))
    ..registerLazySingleton(() => ClockOutUseCase(sl()))
    ..registerLazySingleton(() => GetAttendanceHistoryUseCase(sl()))
    ..registerLazySingleton(() => GetMyShiftsUseCase(sl()))
    ..registerFactory(() => MyShiftCubit(sl(), sl(), sl()))
    ..registerFactory(() => AttendanceHistoryCubit(sl()))
    ..registerFactory(() => MyShiftsCubit(sl()));
}
