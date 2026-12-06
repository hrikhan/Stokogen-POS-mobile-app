import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/network/paginated.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/entities/overview.dart';
import '../../domain/entities/revenue.dart';
import '../models/parsers.dart';

/// Raw API access for platform, businesses and invoices. Throws DioException;
/// repositories map it to Failure.
class BillingRemoteDataSource {
  const BillingRemoteDataSource(this._dio);
  final Dio _dio;

  Map<String, dynamic> _range(String? from, String? to, int months) => {
    if (from != null && to != null) ...{'date_from': from, 'date_to': to},
    'months': months,
  };

  // ---- platform
  Future<RevenueSummary> revenue(String? from, String? to, int months) async {
    final r = await _dio.get<dynamic>(
      '/api/admin/revenue/',
      queryParameters: _range(from, to, months),
    );
    return BillingParsers.revenue(unwrapObject(r));
  }

  Future<OverviewSummary> overview(String? from, String? to, int months) async {
    final r = await _dio.get<dynamic>(
      '/api/admin/overview/',
      queryParameters: _range(from, to, months),
    );
    return BillingParsers.overview(unwrapObject(r));
  }

  Future<File> exportCsv(String from, String to) async {
    final r = await _dio.get<String>(
      '/api/admin/revenue/export/',
      queryParameters: {'date_from': from, 'date_to': to},
      options: Options(responseType: ResponseType.plain),
    );
    return _writeTemp('stokogen_payments_${from}_to_$to.csv', r.data ?? '');
  }

  // ---- businesses
  Future<Paginated<BusinessSummary>> businesses(
    int page,
    String? search,
    String? status,
  ) => getPage(
    _dio,
    '/api/businesses/',
    page: page,
    query: {
      if (search != null && search.isNotEmpty) 'search': search,
      'subscription_status': ?status,
    },
    fromJson: BillingParsers.business,
  );

  Future<BusinessInsights> insights(String id) async {
    final r = await _dio.get<dynamic>('/api/admin/businesses/$id/insights/');
    return BillingParsers.insights(unwrapObject(r));
  }

  Future<List<Plan>> plans() =>
      getAll(_dio, '/api/plans/', fromJson: BillingParsers.plan);

  Future<List<String>> timeZones() async {
    final r = await _dio.get<Map<String, dynamic>>('/api/time-zones/');
    return (r.data?['data'] as List? ?? const []).cast<String>();
  }

  Future<List<({String code, String name})>> currencies() async {
    final r = await _dio.get<Map<String, dynamic>>('/api/currencies/');
    return (r.data?['data'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((c) => (code: '${c['code']}', name: '${c['name']}'))
        .toList();
  }

  /// Returns the API success message.
  Future<String> _post(String path, [Object? data]) async {
    final r = await _dio.post<dynamic>(path, data: data);
    final body = r.data;
    return body is Map ? '${body['message'] ?? 'Done'}' : 'Done';
  }

  Future<String> changeSubscription(String id, Map<String, dynamic> body) =>
      _post('/api/businesses/$id/change-subscription/', body);
  Future<String> grantTrial(String id, Map<String, dynamic> body) =>
      _post('/api/businesses/$id/grant-trial/', body);
  Future<String> extend(String id, Map<String, dynamic> body) =>
      _post('/api/admin/businesses/$id/extend/', body);
  Future<String> suspend(String id, String reason) =>
      _post('/api/admin/businesses/$id/suspend/', {'reason': reason});
  Future<String> reactivate(String id) =>
      _post('/api/admin/businesses/$id/reactivate/');
  Future<String> resendLogin(String id) =>
      _post('/api/admin/businesses/$id/resend-login/');

  Future<String> register(Map<String, dynamic> body) async {
    final r = await _dio.post<dynamic>(
      '/api/auth/register/business-admin/',
      data: body,
    );
    final d = r.data;
    return d is Map
        ? '${d['message'] ?? 'Business registered.'}'
        : 'Business registered.';
  }

  // ---- invoices
  Future<Paginated<Invoice>> invoices(int page, InvoiceFilter f) => getPage(
    _dio,
    '/api/admin/invoices/',
    page: page,
    query: f.toQuery(),
    fromJson: BillingParsers.invoice,
  );

  Future<Invoice> invoice(String id) async => BillingParsers.invoice(
    unwrapObject(await _dio.get<dynamic>('/api/admin/invoices/$id/')),
  );

  Future<Invoice> recordPayment(String id, Map<String, dynamic> body) async =>
      BillingParsers.invoice(
        unwrapObject(
          await _dio.post<dynamic>(
            '/api/admin/invoices/$id/payments/',
            data: body,
          ),
        ),
      );

  Future<Invoice> recordRefund(String id, Map<String, dynamic> body) async =>
      BillingParsers.invoice(
        unwrapObject(
          await _dio.post<dynamic>(
            '/api/admin/invoices/$id/refunds/',
            data: body,
          ),
        ),
      );

  Future<Invoice> voidInvoice(String id, String reason) async =>
      BillingParsers.invoice(
        unwrapObject(
          await _dio.post<dynamic>(
            '/api/admin/invoices/$id/void/',
            data: {'reason': reason},
          ),
        ),
      );

  Future<String> send(String id) async {
    final r = await _dio.post<dynamic>('/api/admin/invoices/$id/send/');
    final d = r.data;
    final sentTo = d is Map && d['data'] is Map
        ? (d['data'] as Map)['sent_to']
        : null;
    return sentTo == null ? 'Invoice emailed' : 'Invoice emailed to $sentTo';
  }

  Future<File> printHtml(String id, String number) async {
    final r = await _dio.get<String>(
      '/api/admin/invoices/$id/print/',
      options: Options(responseType: ResponseType.plain),
    );
    return _writeTemp('$number.html', r.data ?? '');
  }

  Future<Paginated<PaymentEntry>> payments(
    int page,
    String? kind,
    String? search,
  ) => getPage(
    _dio,
    '/api/admin/payments/',
    page: page,
    query: {
      'kind': ?kind,
      if (search != null && search.isNotEmpty) 'search': search,
    },
    fromJson: BillingParsers.payment,
  );

  Future<File> _writeTemp(String name, String content) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}${Platform.pathSeparator}$name');
    return f.writeAsString(content);
  }
}
