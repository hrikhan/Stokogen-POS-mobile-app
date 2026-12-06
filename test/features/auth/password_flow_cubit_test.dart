import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/features/auth/domain/repositories/password_repository.dart';
import 'package:stokogen_mobile/features/auth/domain/usecases/password_usecases.dart';
import 'package:stokogen_mobile/features/auth/presentation/bloc/password_flow_cubit.dart';

class _MockRepo extends Mock implements PasswordRepository {}

PasswordFlowCubit _cubit(_MockRepo r, PasswordFlowMode mode) =>
    PasswordFlowCubit(
      mode: mode,
      requestChangeOtp: RequestChangeOtpUseCase(r),
      verifyChangeOtp: VerifyChangeOtpUseCase(r),
      changePassword: ChangePasswordUseCase(r),
      requestResetOtp: RequestResetOtpUseCase(r),
      verifyResetOtp: VerifyResetOtpUseCase(r),
      confirmReset: ConfirmResetUseCase(r),
      resendCooldown: 0,
    );

void main() {
  late _MockRepo repo;
  setUp(() => repo = _MockRepo());

  group('validatePassword', () {
    test('rules', () {
      expect(PasswordFlowCubit.validatePassword('short', 'short'), isNotNull);
      expect(
        PasswordFlowCubit.validatePassword('12345678', '12345678'),
        contains('digits'),
      );
      expect(
        PasswordFlowCubit.validatePassword('Str0ng-Pass', 'other'),
        contains('match'),
      );
      expect(
        PasswordFlowCubit.validatePassword('Str0ng-Pass', 'Str0ng-Pass'),
        isNull,
      );
    });
  });

  group('change flow', () {
    blocTest<PasswordFlowCubit, PasswordFlowState>(
      'send code moves to otp step',
      build: () {
        when(
          () => repo.requestChangeOtp(),
        ).thenAnswer((_) async => const Right(unit));
        return _cubit(repo, PasswordFlowMode.change);
      },
      act: (c) => c.sendCode(),
      expect: () => [
        isA<PasswordFlowState>().having((s) => s.loading, 'loading', true),
        isA<PasswordFlowState>().having(
          (s) => s.step,
          'step',
          PasswordStep.otp,
        ),
      ],
    );

    blocTest<PasswordFlowCubit, PasswordFlowState>(
      '429 shows the wait message',
      build: () {
        when(() => repo.requestChangeOtp()).thenAnswer(
          (_) async => const Left(RateLimitFailure('Try again in 40 minutes.')),
        );
        return _cubit(repo, PasswordFlowMode.change);
      },
      act: (c) => c.sendCode(),
      verify: (c) {
        expect(c.state.error, 'Try again in 40 minutes.');
        expect(c.state.step, PasswordStep.start);
      },
    );

    blocTest<PasswordFlowCubit, PasswordFlowState>(
      'bad otp format is rejected without a request',
      build: () => _cubit(repo, PasswordFlowMode.change),
      act: (c) => c.verifyOtp('12'),
      verify: (c) {
        expect(c.state.error, isNotNull);
        verifyNever(() => repo.verifyChangeOtp(any()));
      },
    );

    blocTest<PasswordFlowCubit, PasswordFlowState>(
      'verify then set password completes',
      build: () {
        when(
          () => repo.verifyChangeOtp('123456'),
        ).thenAnswer((_) async => const Right('tok'));
        when(
          () => repo.changePassword(
            verificationToken: 'tok',
            newPassword: 'Str0ng-Pass!',
            confirm: 'Str0ng-Pass!',
          ),
        ).thenAnswer((_) async => const Right(unit));
        return _cubit(repo, PasswordFlowMode.change);
      },
      act: (c) async {
        await c.verifyOtp('123456');
        await c.submitPassword('Str0ng-Pass!', 'Str0ng-Pass!');
      },
      verify: (c) => expect(c.state.step, PasswordStep.done),
    );
  });

  group('forgot flow', () {
    blocTest<PasswordFlowCubit, PasswordFlowState>(
      'invalid email is rejected',
      build: () => _cubit(repo, PasswordFlowMode.forgot),
      act: (c) => c.sendCode(email: 'nope'),
      verify: (c) {
        expect(c.state.error, contains('valid email'));
        verifyNever(() => repo.requestResetOtp(any()));
      },
    );

    blocTest<PasswordFlowCubit, PasswordFlowState>(
      'uses email in verify and confirm',
      build: () {
        when(
          () => repo.requestResetOtp('a@b.com'),
        ).thenAnswer((_) async => const Right(unit));
        when(
          () => repo.verifyResetOtp(email: 'a@b.com', otp: '654321'),
        ).thenAnswer((_) async => const Right('t2'));
        when(
          () => repo.confirmReset(
            email: 'a@b.com',
            verificationToken: 't2',
            newPassword: 'Br4nd-New!1',
            confirm: 'Br4nd-New!1',
          ),
        ).thenAnswer((_) async => const Right(unit));
        return _cubit(repo, PasswordFlowMode.forgot);
      },
      act: (c) async {
        await c.sendCode(email: 'a@b.com');
        await c.verifyOtp('654321');
        await c.submitPassword('Br4nd-New!1', 'Br4nd-New!1');
      },
      verify: (c) => expect(c.state.step, PasswordStep.done),
    );
  });
}
