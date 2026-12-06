import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import 'data/datasources/staff_remote_data_source.dart';
import 'data/repositories/staff_repository_impl.dart';
import 'domain/entities/staff_member.dart';
import 'domain/repositories/staff_repository.dart';
import 'domain/usecases/staff_usecases.dart';
import 'presentation/bloc/attendance_cubit.dart';
import 'presentation/bloc/shifts_cubit.dart';
import 'presentation/bloc/staff_list_cubit.dart';
import 'presentation/bloc/staff_options_cubit.dart';
import 'presentation/pages/attendance_form_page.dart';
import 'presentation/pages/attendance_page.dart';
import 'presentation/pages/bulk_shift_page.dart';
import 'presentation/pages/shift_form_page.dart';
import 'presentation/pages/shifts_page.dart';
import 'presentation/pages/staff_form_page.dart';
import 'presentation/pages/staff_list_page.dart';

void registerStaffModule(GetIt sl) {
  sl
    // data sources
    ..registerLazySingleton(() => StaffRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton(() => ShiftRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton(
      () => AttendanceRemoteDataSource(sl<DioClient>().dio),
    )
    // repositories
    ..registerLazySingleton<StaffRepository>(() => StaffRepositoryImpl(sl()))
    ..registerLazySingleton<ShiftRepository>(() => ShiftRepositoryImpl(sl()))
    ..registerLazySingleton<AttendanceRepository>(
      () => AttendanceRepositoryImpl(sl()),
    )
    // use cases
    ..registerLazySingleton(() => GetStaffPageUseCase(sl()))
    ..registerLazySingleton(() => GetAllStaffUseCase(sl()))
    ..registerLazySingleton(() => SaveStaffUseCase(sl()))
    ..registerLazySingleton(() => DeleteStaffUseCase(sl()))
    ..registerLazySingleton(() => ResendStaffLoginUseCase(sl()))
    ..registerLazySingleton(() => GetShiftsUseCase(sl()))
    ..registerLazySingleton(() => SaveShiftUseCase(sl()))
    ..registerLazySingleton(() => CreateBulkShiftsUseCase(sl()))
    ..registerLazySingleton(() => DeleteShiftUseCase(sl()))
    ..registerLazySingleton(() => GetAttendanceUseCase(sl()))
    ..registerLazySingleton(() => SaveAttendanceUseCase(sl()))
    ..registerLazySingleton(() => DeleteAttendanceUseCase(sl()))
    ..registerLazySingleton(() => GetAttendanceSummaryUseCase(sl()))
    // cubits (param1 = branchId, param2 = staffId)
    ..registerFactoryParam<StaffListCubit, String?, void>(
      (branchId, _) => StaffListCubit(
        getStaff: sl(),
        deleteStaff: sl(),
        resendLogin: sl(),
        branchId: branchId,
      ),
    )
    ..registerFactoryParam<StaffOptionsCubit, String?, void>(
      (branchId, _) => StaffOptionsCubit(sl(), branchId),
    )
    ..registerFactoryParam<ShiftsCubit, String?, String?>(
      (branchId, staffId) => ShiftsCubit(
        getShifts: sl(),
        deleteShift: sl(),
        branchId: branchId,
        staffId: staffId,
      ),
    )
    ..registerFactoryParam<AttendanceCubit, String?, String?>(
      (branchId, staffId) => AttendanceCubit(
        getAttendance: sl(),
        deleteAttendance: sl(),
        branchId: branchId,
        staffId: staffId,
      ),
    )
    ..registerFactoryParam<AttendanceSummaryCubit, String?, void>(
      (branchId, _) => AttendanceSummaryCubit(sl(), branchId),
    );
}

final staffRoutes = <RouteBase>[
  GoRoute(path: '/staff', builder: (_, _) => const StaffListPage()),
  GoRoute(
    path: '/staff/form',
    builder: (_, s) => StaffFormPage(staff: s.extra as StaffMember?),
  ),
  GoRoute(
    path: '/team/shifts',
    builder: (_, s) => ShiftsPage(staff: s.extra as StaffMember?),
  ),
  GoRoute(
    path: '/team/shifts/form',
    builder: (_, s) => ShiftFormPage(
      args: (s.extra as ShiftFormArgs?) ?? const ShiftFormArgs(),
    ),
  ),
  GoRoute(path: '/team/shifts/bulk', builder: (_, _) => const BulkShiftPage()),
  GoRoute(
    path: '/team/attendance',
    builder: (_, s) => AttendancePage(staff: s.extra as StaffMember?),
  ),
  GoRoute(
    path: '/team/attendance/form',
    builder: (_, s) => AttendanceFormPage(
      args: (s.extra as AttendanceFormArgs?) ?? const AttendanceFormArgs(),
    ),
  ),
];
