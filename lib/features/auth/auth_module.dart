import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/dio_client.dart';
import '../../core/storage/token_storage.dart';
import 'data/datasources/auth_remote_data_source.dart';
import 'data/datasources/password_remote_data_source.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'data/repositories/password_repository_impl.dart';
import 'data/repositories/profile_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';
import 'domain/repositories/password_repository.dart';
import 'domain/repositories/profile_repository.dart';
import 'domain/usecases/auth_usecases.dart';
import 'domain/usecases/password_usecases.dart';
import 'presentation/bloc/auth_bloc.dart';
import 'presentation/bloc/login_cubit.dart';
import 'presentation/bloc/password_flow_cubit.dart';
import 'presentation/bloc/profile_cubit.dart';
import 'presentation/pages/password_flow_page.dart';
import 'presentation/pages/profile_page.dart';

void registerAuthModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => AuthRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton(() => LoginUseCase(sl()))
    ..registerLazySingleton(() => RestoreSessionUseCase(sl()))
    ..registerLazySingleton(() => LogoutUseCase(sl()))
    // Session bloc is app-wide.
    ..registerLazySingleton(() => AuthBloc(restoreSession: sl(), logout: sl()))
    ..registerFactory(() => LoginCubit(sl()))
    // Password flows
    ..registerLazySingleton(() => PasswordRemoteDataSource(sl<DioClient>().dio))
    ..registerLazySingleton<PasswordRepository>(
      () => PasswordRepositoryImpl(sl(), sl<TokenStorage>()),
    )
    ..registerLazySingleton(() => RequestChangeOtpUseCase(sl()))
    ..registerLazySingleton(() => VerifyChangeOtpUseCase(sl()))
    ..registerLazySingleton(() => ChangePasswordUseCase(sl()))
    ..registerLazySingleton(() => RequestResetOtpUseCase(sl()))
    ..registerLazySingleton(() => VerifyResetOtpUseCase(sl()))
    ..registerLazySingleton(() => ConfirmResetUseCase(sl()))
    ..registerFactoryParam<PasswordFlowCubit, PasswordFlowMode, void>(
      (mode, _) => PasswordFlowCubit(
        mode: mode,
        requestChangeOtp: sl(),
        verifyChangeOtp: sl(),
        changePassword: sl(),
        requestResetOtp: sl(),
        verifyResetOtp: sl(),
        confirmReset: sl(),
      ),
    )
    // Profile
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(sl<DioClient>().dio),
    )
    ..registerFactory(() => ProfileCubit(sl()));
}

/// Secondary routes pushed above the role shell.
final authRoutes = <RouteBase>[
  GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
  GoRoute(
    path: '/profile/change-password',
    builder: (_, _) => const PasswordFlowPage(mode: PasswordFlowMode.change),
  ),
];
