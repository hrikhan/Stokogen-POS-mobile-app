import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/user.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/change_password_required_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/shell/presentation/role_shell.dart';
import 'feature_routes.dart';
import '../../shared/widgets/not_found_page.dart';

class AppRoutes {
  const AppRoutes._();
  static const splash = '/splash';
  static const login = '/login';
  static const changePassword = '/change-password';
  static const home = '/';
}

/// Re-evaluates redirects whenever the session changes.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<AuthState> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<AuthState> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

GoRouter buildRouter(AuthBloc auth) => GoRouter(
  initialLocation: AppRoutes.splash,
  refreshListenable: _AuthRefresh(auth.stream),
  redirect: (context, state) {
    final s = auth.state;
    final loc = state.matchedLocation;

    switch (s.status) {
      case AuthStatus.unknown:
      case AuthStatus.failure:
        return loc == AppRoutes.splash ? null : AppRoutes.splash;
      case AuthStatus.unauthenticated:
        return loc == AppRoutes.login ? null : AppRoutes.login;
      case AuthStatus.authenticated:
        final User user = s.user!;
        if (user.mustChangePassword) {
          return loc == AppRoutes.changePassword
              ? null
              : AppRoutes.changePassword;
        }
        if (loc == AppRoutes.splash ||
            loc == AppRoutes.login ||
            loc == AppRoutes.changePassword) {
          return AppRoutes.home;
        }
        return null;
    }
  },
  routes: [
    GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashPage()),
    GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginPage()),
    GoRoute(
      path: AppRoutes.changePassword,
      builder: (_, _) => const ChangePasswordRequiredPage(),
    ),
    GoRoute(path: AppRoutes.home, builder: (_, _) => const RoleShell()),
    ...featureRoutes(),
  ],
  errorBuilder: (_, _) => const NotFoundPage(),
);
