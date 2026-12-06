import 'package:dio/dio.dart';

import '../../../../core/network/paginated.dart';

class BusinessRemoteDataSource {
  const BusinessRemoteDataSource(this._dio);
  final Dio _dio;

  Future<JsonMap> getMine() async =>
      unwrapObject(await _dio.get<dynamic>('/api/businesses/me/'));

  Future<JsonMap> patch(Map<String, dynamic> body) async => unwrapObject(
    await _dio.patch<dynamic>('/api/businesses/me/', data: body),
  );

  Future<JsonMap> uploadLogo(String path) async {
    final form = FormData.fromMap({'logo': await MultipartFile.fromFile(path)});
    return unwrapObject(
      await _dio.patch<dynamic>('/api/businesses/me/', data: form),
    );
  }

  Future<List<String>> timeZones() async {
    final res = await _dio.get<dynamic>('/api/time-zones/');
    final data = (res.data as Map)['data'] as List;
    return data.cast<String>();
  }

  Future<List<JsonMap>> currencies() async {
    final res = await _dio.get<dynamic>('/api/currencies/');
    final data = (res.data as Map)['data'] as List;
    return data.cast<JsonMap>();
  }
}

class BranchAdminRemoteDataSource {
  const BranchAdminRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<JsonMap>> list() =>
      getAll<JsonMap>(_dio, '/api/branches/', fromJson: (j) => j);

  Future<JsonMap> create(Map<String, dynamic> body) async =>
      unwrapObject(await _dio.post<dynamic>('/api/branches/', data: body));

  Future<JsonMap> update(String id, Map<String, dynamic> body) async =>
      unwrapObject(await _dio.patch<dynamic>('/api/branches/$id/', data: body));

  Future<void> delete(String id) => _dio.delete<dynamic>('/api/branches/$id/');
}

class LoyaltyRemoteDataSource {
  const LoyaltyRemoteDataSource(this._dio);
  final Dio _dio;

  Future<JsonMap> get() async =>
      unwrapObject(await _dio.get<dynamic>('/api/loyalty-settings/'));

  Future<JsonMap> patch(Map<String, dynamic> body) async => unwrapObject(
    await _dio.patch<dynamic>('/api/loyalty-settings/', data: body),
  );
}

class BillingRemoteDataSource {
  const BillingRemoteDataSource(this._dio);
  final Dio _dio;

  /// Returns null on 404 (no subscription yet).
  Future<JsonMap?> currentSubscription() async {
    try {
      return unwrapObject(
        await _dio.get<dynamic>('/api/subscriptions/current/'),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<List<JsonMap>> usage() async {
    final res = await _dio.get<dynamic>('/api/subscriptions/usage/');
    final body = res.data;
    final limits = body is Map
        ? (body['limits'] ??
              (body['data'] is Map ? (body['data'] as Map)['limits'] : null))
        : null;
    return (limits as List? ?? const []).cast<JsonMap>();
  }

  Future<Paginated<JsonMap>> invoices(int page) => getPage<JsonMap>(
    _dio,
    '/api/billing/invoices/',
    page: page,
    fromJson: (j) => j,
  );

  Future<List<JsonMap>> plans() =>
      getAll<JsonMap>(_dio, '/api/plans/', fromJson: (j) => j);

  Future<JsonMap> requestPlan(String planId, String? coupon) async =>
      unwrapObject(
        await _dio.post<dynamic>(
          '/api/billing/plan-requests/',
          data: {'plan_id': planId, 'coupon_code': coupon ?? ''},
        ),
      );

  Future<JsonMap> cancel(String invoiceId) async => unwrapObject(
    await _dio.post<dynamic>('/api/billing/invoices/$invoiceId/cancel/'),
  );

  Future<JsonMap> validateCoupon(String code, String planId) async =>
      unwrapObject(
        await _dio.post<dynamic>(
          '/api/billing/coupons/validate/',
          data: {'code': code, 'plan_id': planId},
        ),
      );

  Future<JsonMap> paymentInfo() async =>
      unwrapObject(await _dio.get<dynamic>('/api/billing/payment-info/'));
}
