import 'package:dio/dio.dart';

import '../../../../core/network/auth_interceptor.dart';

class LoginResponse {
  const LoginResponse({
    required this.user,
    required this.access,
    required this.refresh,
  });
  final Map<String, dynamic> user;
  final String access;
  final String refresh;
}

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);
  final Dio _dio;

  Future<LoginResponse> login(String email, String password) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login/',
      data: {'email': email, 'password': password},
      options: Options(extra: {kSkipAuth: true}),
    );
    final d = res.data!;
    final tokens = d['tokens'] as Map<String, dynamic>;
    return LoginResponse(
      user: d['user'] as Map<String, dynamic>,
      access: tokens['access'] as String,
      refresh: tokens['refresh'] as String,
    );
  }

  Future<Map<String, dynamic>> me() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/auth/me/');
    return res.data!['user'] as Map<String, dynamic>;
  }

  Future<void> logout(String refresh) =>
      _dio.post<dynamic>('/api/auth/logout/', data: {'refresh': refresh});
}
