import 'package:get_it/get_it.dart';

import '../../features/auth/auth_module.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/branch/data/branch_repository_impl.dart';
import '../../features/branch/domain/branch_repository.dart';
import '../../features/branch/presentation/branch_cubit.dart';
import '../network/dio_client.dart';
import '../realtime/realtime_service.dart';
import '../storage/token_storage.dart';
import 'feature_modules.dart';

final GetIt sl = GetIt.instance;

/// Registers shared services, then each feature module.
Future<void> configureDependencies() async {
  sl.registerLazySingleton<TokenStorage>(TokenStorage.new);
  sl.registerLazySingleton<DioClient>(
    () => DioClient(
      tokens: sl(),
      // Resolved lazily to avoid a construction cycle with AuthBloc.
      onSessionExpired: () => sl<AuthBloc>().add(const AuthSessionExpired()),
    ),
  );
  sl.registerLazySingleton<RealtimeService>(
    () => RealtimeService(sl(), sl<DioClient>().dio),
  );

  // Selected branch is app-wide state (see BranchCubit).
  sl.registerLazySingleton<BranchRepository>(
    () => BranchRepositoryImpl(sl<DioClient>().dio),
  );
  sl.registerLazySingleton<BranchCubit>(() => BranchCubit(sl()));

  registerAuthModule(sl);
  registerFeatureModules(sl);
}
