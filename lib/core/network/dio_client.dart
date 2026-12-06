import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

/// Central Dio factory: base URL, timeouts, auth + refresh, debug logging.
class DioClient {
  DioClient({
    required TokenStorage tokens,
    required void Function() onSessionExpired,
  }) {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: const {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        tokens: tokens,
        onSessionExpired: onSessionExpired,
      ),
    );
    if (kDebugMode) {
      // Headers/bodies are never logged: they contain tokens and passwords.
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          requestBody: false,
          responseBody: false,
        ),
      );
    }
  }

  late final Dio dio;
}
