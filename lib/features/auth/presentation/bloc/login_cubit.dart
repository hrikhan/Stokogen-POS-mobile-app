import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/user.dart';
import '../../domain/usecases/auth_usecases.dart';

class LoginState extends Equatable {
  const LoginState({
    this.loading = false,
    this.error,
    this.user,
    this.obscure = true,
  });
  final bool loading;
  final String? error;
  final User? user;
  final bool obscure;

  LoginState copyWith({
    bool? loading,
    String? error,
    User? user,
    bool? obscure,
    bool clearError = false,
  }) => LoginState(
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    user: user ?? this.user,
    obscure: obscure ?? this.obscure,
  );

  @override
  List<Object?> get props => [loading, error, user, obscure];
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._login) : super(const LoginState());
  final LoginUseCase _login;

  void toggleObscure() => emit(state.copyWith(obscure: !state.obscure));

  Future<void> submit(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      emit(state.copyWith(error: 'Enter your email and password.'));
      return;
    }
    emit(state.copyWith(loading: true, clearError: true));
    final r = await _login(email: email, password: password);
    r.fold(
      (f) => emit(state.copyWith(loading: false, error: f.message)),
      (u) => emit(state.copyWith(loading: false, user: u)),
    );
  }
}
