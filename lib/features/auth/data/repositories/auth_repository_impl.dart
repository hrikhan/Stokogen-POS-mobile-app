import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._tokens);
  final AuthRemoteDataSource _remote;
  final TokenStorage _tokens;

  @override
  Future<Either<Failure, User>> login({
    required String email,
    required String password,
  }) async {
    try {
      final r = await _remote.login(email.trim(), password);
      await _tokens.save(access: r.access, refresh: r.refresh);
      return Right(UserModel.fromJson(r.user));
    } on DioException catch (e) {
      return Left(_loginFailure(e));
    }
  }

  @override
  Future<Either<Failure, User?>> restoreSession() async {
    if (await _tokens.refresh == null) return const Right(null);
    try {
      return Right(UserModel.fromJson(await _remote.me()));
    } on DioException catch (e) {
      final f = mapDioError(e);
      if (f is UnauthorizedFailure) {
        await _tokens.clear();
        return const Right(null);
      }
      return Left(f);
    }
  }

  @override
  Future<void> logout() async {
    final refresh = await _tokens.refresh;
    try {
      if (refresh != null) {
        await _remote.logout(refresh);
      }
    } catch (_) {
      // Always discard local tokens, even if the call fails.
    } finally {
      await _tokens.clear();
    }
  }

  Failure _loginFailure(DioException e) {
    final data = e.response?.data;
    if (e.response?.statusCode == 400 && data is Map) {
      final nf = data['non_field_errors'];
      if (nf is List && nf.isNotEmpty) {
        return ValidationFailure(nf.first.toString());
      }
    }
    return mapDioError(e);
  }
}
