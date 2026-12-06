import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';

/// Marks a request as public (no bearer token, no refresh on 401).
const String kSkipAuth = 'skipAuth';
const String _kRetried = 'retried';

/// Adds headers, and on 401 performs a **single-flight** token refresh
/// (refresh tokens rotate, so parallel refreshes would break the session).
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.tokens,
    required this.onSessionExpired,
  }) : _refreshDio = Dio(
         BaseOptions(
           baseUrl: AppConfig.apiBaseUrl,
           connectTimeout: AppConfig.connectTimeout,
           receiveTimeout: AppConfig.receiveTimeout,
         ),
       );

  final Dio dio;
  final TokenStorage tokens;
  final void Function() onSessionExpired;
  final Dio _refreshDio;

  Completer<bool>? _refreshing;
  String? _timeZone;

  Future<String> _tz() async {
    if (_timeZone != null) return _timeZone!;
    try {
      _timeZone = (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      _timeZone = 'UTC';
    }
    return _timeZone!;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['X-Timezone'] = await _tz();
    if (options.extra[kSkipAuth] != true) {
      final token = await tokens.access;
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    final is401 = err.response?.statusCode == 401;
    if (!is401 ||
        req.extra[kSkipAuth] == true ||
        req.extra[_kRetried] == true) {
      return handler.next(err);
    }

    final ok = await _refreshOnce();
    if (!ok) {
      onSessionExpired();
      return handler.next(err);
    }

    try {
      req.extra[_kRetried] = true;
      req.headers['Authorization'] = 'Bearer ${await tokens.access}';
      handler.resolve(await dio.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<bool> _refreshOnce() {
    final running = _refreshing;
    if (running != null) return running.future;

    final c = _refreshing = Completer<bool>();
    () async {
      try {
        final refresh = await tokens.refresh;
        if (refresh == null) return c.complete(false);
        final res = await _refreshDio.post<Map<String, dynamic>>(
          '/api/auth/token/refresh/',
          data: {'refresh': refresh},
        );
        final data = res.data!;
        await tokens.save(
          access: data['access'] as String,
          refresh: data['refresh'] as String,
        );
        c.complete(true);
      } catch (_) {
        await tokens.clear();
        c.complete(false);
      } finally {
        _refreshing = null;
      }
    }();
    return c.future;
  }
}
