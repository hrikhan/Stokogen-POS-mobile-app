import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../repositories/password_repository.dart';

class RequestChangeOtpUseCase {
  const RequestChangeOtpUseCase(this._r);
  final PasswordRepository _r;
  Future<Either<Failure, Unit>> call() => _r.requestChangeOtp();
}

class VerifyChangeOtpUseCase {
  const VerifyChangeOtpUseCase(this._r);
  final PasswordRepository _r;
  Future<Either<Failure, String>> call(String otp) => _r.verifyChangeOtp(otp);
}

class ChangePasswordUseCase {
  const ChangePasswordUseCase(this._r);
  final PasswordRepository _r;
  Future<Either<Failure, Unit>> call({
    required String verificationToken,
    required String newPassword,
    required String confirm,
  }) => _r.changePassword(
    verificationToken: verificationToken,
    newPassword: newPassword,
    confirm: confirm,
  );
}

class RequestResetOtpUseCase {
  const RequestResetOtpUseCase(this._r);
  final PasswordRepository _r;
  Future<Either<Failure, Unit>> call(String email) => _r.requestResetOtp(email);
}

class VerifyResetOtpUseCase {
  const VerifyResetOtpUseCase(this._r);
  final PasswordRepository _r;
  Future<Either<Failure, String>> call({
    required String email,
    required String otp,
  }) => _r.verifyResetOtp(email: email, otp: otp);
}

class ConfirmResetUseCase {
  const ConfirmResetUseCase(this._r);
  final PasswordRepository _r;
  Future<Either<Failure, Unit>> call({
    required String email,
    required String verificationToken,
    required String newPassword,
    required String confirm,
  }) => _r.confirmReset(
    email: email,
    verificationToken: verificationToken,
    newPassword: newPassword,
    confirm: confirm,
  );
}
