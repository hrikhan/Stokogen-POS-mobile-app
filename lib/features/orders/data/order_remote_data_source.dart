import 'package:dio/dio.dart';

import '../../../core/network/paginated.dart';
import '../domain/order_entities.dart';
import 'order_models.dart';

class OrderRemoteDataSource {
  const OrderRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paginated<Order>> list(OrderQuery q, int page) => getPage(
    _dio,
    '/api/orders/',
    page: page,
    query: {
      'branch_id': q.branchId,
      if (q.search.trim().isNotEmpty) 'search': q.search.trim(),
      if (q.paymentStatus != null) 'payment_status': q.paymentStatus!.api,
      if (q.type != null) 'order_type': q.type!.api,
      if (q.customerId != null) 'customer_id': q.customerId,
      if (q.tableId != null) 'table_id': q.tableId,
      'ordering': q.ordering,
    },
    fromJson: OrderModels.order,
  );

  Future<Order> get(String id) async => OrderModels.order(
    unwrapObject(await _dio.get<dynamic>('/api/orders/$id/')),
  );

  Future<Order> create(NewOrder o) async => OrderModels.order(
    unwrapObject(
      await _dio.post<dynamic>('/api/orders/', data: OrderModels.createBody(o)),
    ),
  );

  Future<Order> patch(String id, OrderPatch p) async => OrderModels.order(
    unwrapObject(
      await _dio.patch<dynamic>(
        '/api/orders/$id/',
        data: OrderModels.patchBody(p),
      ),
    ),
  );

  Future<void> delete(String id) => _dio.delete<dynamic>('/api/orders/$id/');

  Future<void> releaseTables(String id) =>
      _dio.post<dynamic>('/api/orders/$id/release-table/');

  Future<Receipt> receipt(String id) async => OrderModels.receipt(
    unwrapObject(await _dio.get<dynamic>('/api/orders/$id/receipt/')),
  );

  Future<String> emailReceipt(String id, String? email) async {
    final res = await _dio.post<dynamic>(
      '/api/orders/$id/receipt/email/',
      data: email == null || email.trim().isEmpty
          ? null
          : {'email': email.trim()},
    );
    final body = res.data;
    return body is Map
        ? '${body['message'] ?? 'Receipt sent'}'
        : 'Receipt sent';
  }

  Future<void> pay(PaymentRequest r) => _dio.post<dynamic>(
    r is SplitPaymentRequest ? '/api/payments/split/' : '/api/payments/',
    data: OrderModels.paymentBody(r),
  );

  Future<void> refund(String paymentId) => _dio.patch<dynamic>(
    '/api/payments/$paymentId/',
    data: {'status': 'REFUNDED'},
  );
}
