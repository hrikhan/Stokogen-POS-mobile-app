import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';

/// Change-password (signed in) and forgot-password (public) share the same
/// three steps: request OTP -> verify OTP (get token) -> set new password.
abstract interface class PasswordRepository {
  Future<Either<Failure, Unit>> requestChangeOtp();
  Future<Either<Failure, String>> verifyChangeOtp(String otp);

  /// On success the repository discards local tokens (all sessions are signed out).
  Future<Either<Failure, Unit>> changePassword({
    required String verificationToken,
    required String newPassword,
    required String confirm,
  });

  Future<Either<Failure, Unit>> requestResetOtp(String email);
  Future<Either<Failure, String>> verifyResetOtp({
    required String email,
    required String otp,
  });
  Future<Either<Failure, Unit>> confirmReset({
    required String email,
    required String verificationToken,
    required String newPassword,
    required String confirm,
  });
}
