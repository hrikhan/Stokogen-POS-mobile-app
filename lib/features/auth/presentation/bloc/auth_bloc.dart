import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/user.dart';
import '../../domain/usecases/auth_usecases.dart';

// ---- events
sealed class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthStarted extends AuthEvent {
  const AuthStarted();
}

class AuthLoggedIn extends AuthEvent {
  const AuthLoggedIn(this.user);
  final User user;
  @override
  List<Object?> get props => [user];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}

/// Password was changed: the server signed every session out; go to login.
class AuthPasswordChanged extends AuthEvent {
  const AuthPasswordChanged();
}

// ---- state
enum AuthStatus { unknown, authenticated, unauthenticated, failure }

class AuthState extends Equatable {
  const AuthState._(
    this.status, {
    this.user,
    this.message,
    this.success = false,
  });
  const AuthState.unknown() : this._(AuthStatus.unknown);
  const AuthState.authenticated(User user)
    : this._(AuthStatus.authenticated, user: user);
  const AuthState.unauthenticated({String? message, bool success = false})
    : this._(AuthStatus.unauthenticated, message: message, success: success);
  const AuthState.failure(String message)
    : this._(AuthStatus.failure, message: message);

  final AuthStatus status;
  final User? user;
  final String? message;

  /// true when [message] is a positive notice (e.g. password changed).
  final bool success;

  @override
  List<Object?> get props => [status, user, message, success];
}

/// App-wide session. Drives router guards.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required RestoreSessionUseCase restoreSession,
    required LogoutUseCase logout,
  }) : _restore = restoreSession,
       _logout = logout,
       super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoggedIn>((e, emit) => emit(AuthState.authenticated(e.user)));
    on<AuthLogoutRequested>(_onLogout);
    on<AuthPasswordChanged>(
      (e, emit) => emit(
        const AuthState.unauthenticated(
          message: 'Password changed. Sign in with your new password.',
          success: true,
        ),
      ),
    );
    on<AuthSessionExpired>(
      (e, emit) => emit(
        const AuthState.unauthenticated(
          message: 'Your session expired. Please sign in again.',
        ),
      ),
    );
  }

  final RestoreSessionUseCase _restore;
  final LogoutUseCase _logout;

  Future<void> _onStarted(AuthStarted e, Emitter<AuthState> emit) async {
    final result = await _restore();
    result.fold(
      (f) => emit(AuthState.failure(f.message)),
      (user) => emit(
        user == null
            ? const AuthState.unauthenticated()
            : AuthState.authenticated(user),
      ),
    );
  }

  Future<void> _onLogout(AuthLogoutRequested e, Emitter<AuthState> emit) async {
    await _logout();
    emit(const AuthState.unauthenticated());
  }
}
