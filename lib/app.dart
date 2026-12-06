import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import 'features/branch/presentation/branch_cubit.dart';
import 'features/superadmin_platform/presentation/bloc/live_announcements_cubit.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'shared/design_system/design_system.dart';

class StokoGenApp extends StatefulWidget {
  const StokoGenApp({super.key});

  @override
  State<StokoGenApp> createState() => _StokoGenAppState();
}

class _StokoGenAppState extends State<StokoGenApp> {
  late final AuthBloc _auth = sl<AuthBloc>()..add(const AuthStarted());
  late final GoRouter _router = buildRouter(_auth);

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _auth),
        BlocProvider.value(value: sl<BranchCubit>()),
        BlocProvider.value(value: sl<LiveAnnouncementsCubit>()),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (p, c) => c.status == AuthStatus.unauthenticated,
        listener: (_, _) => sl<BranchCubit>().clear(),
        child: MaterialApp.router(
          title: 'StokoGen',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        // Light only until every screen is verified in dark.
        themeMode: ThemeMode.light,
          routerConfig: _router,
        ),
      ),
    );
  }
}
