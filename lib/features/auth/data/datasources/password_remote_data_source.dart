import 'package:dio/dio.dart';

import '../../../../core/network/auth_interceptor.dart';

class PasswordRemoteDataSource {
  const PasswordRemoteDataSource(this._dio);
  final Dio _dio;

  static final _public = Options(extra: {kSkipAuth: true});

  Future<void> requestChangeOtp() =>
      _dio.post<dynamic>('/api/auth/change-password/request-otp/');

  Future<String> verifyChangeOtp(String otp) async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/api/auth/change-password/verify-otp/',
      data: {'otp': otp},
    );
    return r.data!['verification_token'] as String;
  }

  Future<void> changePassword(String token, String pw, String confirm) =>
      _dio.post<dynamic>(
        '/api/auth/change-password/',
        data: {
          'verification_token': token,
          'new_password': pw,
          'new_password_confirm': confirm,
        },
      );

  Future<void> requestResetOtp(String email) => _dio.post<dynamic>(
    '/api/auth/password-reset/',
    data: {'email': email},
    options: _public,
  );

  Future<String> verifyResetOtp(String email, String otp) async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/api/auth/password-reset/verify-otp/',
      data: {'email': email, 'otp': otp},
      options: _public,
    );
    return r.data!['verification_token'] as String;
  }

  Future<void> confirmReset(
    String email,
    String token,
    String pw,
    String confirm,
  ) => _dio.post<dynamic>(
    '/api/auth/password-reset/confirm/',
    data: {
      'email': email,
      'verification_token': token,
      'new_password': pw,
      'new_password_confirm': confirm,
    },
    options: _public,
  );
}
