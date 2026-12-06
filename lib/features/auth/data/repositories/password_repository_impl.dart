import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/repositories/password_repository.dart';
import '../datasources/password_remote_data_source.dart';

class PasswordRepositoryImpl implements PasswordRepository {
  PasswordRepositoryImpl(this._remote, this._tokens);
  final PasswordRemoteDataSource _remote;
  final TokenStorage _tokens;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on DioException catch (e) {
      return Left(mapDioError(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> requestChangeOtp() => _guard(() async {
    await _remote.requestChangeOtp();
    return unit;
  });

  @override
  Future<Either<Failure, String>> verifyChangeOtp(String otp) =>
      _guard(() => _remote.verifyChangeOtp(otp));

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String verificationToken,
    required String newPassword,
    required String confirm,
  }) => _guard(() async {
    await _remote.changePassword(verificationToken, newPassword, confirm);
    // Every session is signed out by the server: drop the stale tokens.
    await _tokens.clear();
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> requestResetOtp(String email) =>
      _guard(() async {
        await _remote.requestResetOtp(email.trim());
        return unit;
      });

  @override
  Future<Either<Failure, String>> verifyResetOtp({
    required String email,
    required String otp,
  }) => _guard(() => _remote.verifyResetOtp(email.trim(), otp));

  @override
  Future<Either<Failure, Unit>> confirmReset({
    required String email,
    required String verificationToken,
    required String newPassword,
    required String confirm,
  }) => _guard(() async {
    await _remote.confirmReset(
      email.trim(),
      verificationToken,
      newPassword,
      confirm,
    );
    return unit;
  });
}
