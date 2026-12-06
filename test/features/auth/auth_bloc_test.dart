import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/auth/domain/entities/user.dart';
import 'package:stokogen_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:stokogen_mobile/features/auth/domain/usecases/auth_usecases.dart';
import 'package:stokogen_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:stokogen_mobile/features/auth/presentation/bloc/login_cubit.dart';

class _MockRepo extends Mock implements AuthRepository {}

const _user = User(
  id: '1',
  email: 'a@b.com',
  role: UserRole.cashier,
  mustChangePassword: false,
);

void main() {
  late _MockRepo repo;
  setUp(() => repo = _MockRepo());

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'no stored session -> unauthenticated',
      build: () {
        when(
          () => repo.restoreSession(),
        ).thenAnswer((_) async => const Right(null));
        return AuthBloc(
          restoreSession: RestoreSessionUseCase(repo),
          logout: LogoutUseCase(repo),
        );
      },
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthState.unauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'restored session -> authenticated',
      build: () {
        when(
          () => repo.restoreSession(),
        ).thenAnswer((_) async => const Right(_user));
        return AuthBloc(
          restoreSession: RestoreSessionUseCase(repo),
          logout: LogoutUseCase(repo),
        );
      },
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthState.authenticated(_user)],
    );

    blocTest<AuthBloc, AuthState>(
      'network failure on start -> failure state',
      build: () {
        when(
          () => repo.restoreSession(),
        ).thenAnswer((_) async => const Left(NetworkFailure()));
        return AuthBloc(
          restoreSession: RestoreSessionUseCase(repo),
          logout: LogoutUseCase(repo),
        );
      },
      act: (b) => b.add(const AuthStarted()),
      expect: () => [
        isA<AuthState>().having((s) => s.status, 'status', AuthStatus.failure),
      ],
    );
  });

  group('LoginCubit', () {
    blocTest<LoginCubit, LoginState>(
      'empty fields -> error, no request',
      build: () => LoginCubit(LoginUseCase(repo)),
      act: (c) => c.submit('', ''),
      expect: () => [
        isA<LoginState>().having((s) => s.error, 'error', isNotNull),
      ],
      verify: (_) => verifyNever(
        () => repo.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ),
    );

    blocTest<LoginCubit, LoginState>(
      'success -> loading then user',
      build: () {
        when(
          () => repo.login(email: 'a@b.com', password: 'pw'),
        ).thenAnswer((_) async => const Right(_user));
        return LoginCubit(LoginUseCase(repo));
      },
      act: (c) => c.submit('a@b.com', 'pw'),
      expect: () => [
        const LoginState(loading: true),
        const LoginState(user: _user),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'bad credentials -> error message',
      build: () {
        when(() => repo.login(email: 'a@b.com', password: 'x')).thenAnswer(
          (_) async =>
              const Left(ValidationFailure('Invalid email or password.')),
        );
        return LoginCubit(LoginUseCase(repo));
      },
      act: (c) => c.submit('a@b.com', 'x'),
      expect: () => [
        const LoginState(loading: true),
        const LoginState(error: 'Invalid email or password.'),
      ],
    );
  });
}
