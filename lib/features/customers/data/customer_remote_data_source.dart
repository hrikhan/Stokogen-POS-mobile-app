import 'package:dio/dio.dart';

import '../../../core/network/paginated.dart';
import '../domain/customer_entities.dart';

class CustomerRemoteDataSource {
  const CustomerRemoteDataSource(this._dio);
  final Dio _dio;

  static Customer customer(JsonMap j) {
    final branch = j['branch'];
    return Customer(
      id: j['id'] as String,
      fullName: (j['full_name'] ?? '') as String,
      branchId: branch is Map ? '${branch['id']}' : '${j['branch_id'] ?? ''}',
      email: (j['email'] ?? '') as String,
      phone: (j['phone'] ?? '') as String,
      address: (j['address'] ?? '') as String,
      loyaltyPoints: (j['loyalty_points'] as num?)?.toInt() ?? 0,
    );
  }

  static LoyaltyTransaction transaction(JsonMap j) => LoyaltyTransaction(
    id: j['id'] as String,
    type: LoyaltyTxType.fromApi(j['transaction_type'] as String?),
    points: (j['points'] as num?)?.toInt() ?? 0,
    balanceAfter: (j['balance_after'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.tryParse('${j['created_at']}')?.toLocal(),
    orderNumber: (j['order_number'] ?? '') as String,
    note: (j['note'] ?? '') as String,
    createdBy: (j['created_by_email'] ?? '') as String,
  );

  Future<Paginated<Customer>> list(String branchId, String search, int page) =>
      getPage(
        _dio,
        '/api/customers/',
        page: page,
        query: {
          'branch_id': branchId,
          if (search.trim().isNotEmpty) 'search': search.trim(),
          'ordering': 'full_name',
        },
        fromJson: customer,
      );

  Future<Customer> get(String id) async =>
      customer(unwrapObject(await _dio.get<dynamic>('/api/customers/$id/')));

  Future<Customer> create(JsonMap body) async => customer(
    unwrapObject(await _dio.post<dynamic>('/api/customers/', data: body)),
  );

  Future<Customer> update(String id, JsonMap body) async => customer(
    unwrapObject(await _dio.patch<dynamic>('/api/customers/$id/', data: body)),
  );

  Future<void> delete(String id) => _dio.delete<dynamic>('/api/customers/$id/');

  Future<LoyaltySettings> settings() async {
    final j = unwrapObject(await _dio.get<dynamic>('/api/loyalty-settings/'));
    return LoyaltySettings(
      isEnabled: j['is_enabled'] == true,
      earnPoints: (j['earn_points'] as num?)?.toInt() ?? 0,
      earnPerAmount: '${j['earn_per_amount'] ?? '0'}',
      pointValue: '${j['point_value'] ?? '0'}',
      minRedeemPoints: (j['min_redeem_points'] as num?)?.toInt() ?? 0,
      maxRedeemPercent: (j['max_redeem_percent'] as num?)?.toInt() ?? 100,
    );
  }

  Future<Paginated<LoyaltyTransaction>> transactions(String id, int page) =>
      getPage(
        _dio,
        '/api/customers/$id/loyalty-transactions/',
        page: page,
        fromJson: transaction,
      );

  Future<LoyaltyTransaction> adjust(String id, int points, String note) async =>
      transaction(
        unwrapObject(
          await _dio.post<dynamic>(
            '/api/customers/$id/loyalty-adjustment/',
            data: {'points': points, 'note': note},
          ),
        ),
      );
}
