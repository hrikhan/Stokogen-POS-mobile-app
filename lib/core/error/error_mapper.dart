import 'package:dio/dio.dart';

import 'failures.dart';

/// Single place where transport errors become domain [Failure]s.
Failure mapDioError(Object error) {
  if (error is! DioException) return const UnknownFailure();

  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.sendTimeout:
      return const TimeoutFailure();
    case DioExceptionType.connectionError:
      return const NetworkFailure();
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode ?? 0;
      final message = extractApiMessage(error.response?.data);
      if (status == 403 &&
          (message ?? '').toLowerCase().contains('temporary password')) {
        return const PasswordChangeRequiredFailure();
      }
      return switch (status) {
        401 => const UnauthorizedFailure(),
        402 => const ReadOnlyFailure(),
        403 => ForbiddenFailure(
          message ?? 'You do not have permission to do this.',
        ),
        404 => const NotFoundFailure(),
        400 ||
        422 => ValidationFailure(message ?? 'Please check the entered data.'),
        429 => RateLimitFailure(
          message ?? 'Too many requests. Please wait a moment.',
        ),
        >= 500 => const ServerFailure(),
        _ => UnknownFailure(message ?? 'Unexpected error.'),
      };
    default:
      return const UnknownFailure();
  }
}

/// Turns any API error body into one user-readable string
/// (`detail` → `non_field_errors` → first message of first field).
String? extractApiMessage(Object? data) {
  if (data is Map) {
    final detail = data['detail'];
    if (detail is String && detail.isNotEmpty) return detail;
    final nf = data['non_field_errors'];
    if (nf is List && nf.isNotEmpty) return nf.join('\n');
    for (final entry in data.entries) {
      if (entry.key == 'success') continue;
      final v = entry.value;
      if (v is List && v.isNotEmpty) return '${v.first}';
      if (v is String && v.isNotEmpty) return v;
    }
  }
  return null;
}
