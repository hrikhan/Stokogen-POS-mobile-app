import 'package:dio/dio.dart';

import '../../../../core/network/paginated.dart';
import '../../domain/entities/report_entities.dart';

class ReportsRemoteDataSource {
  const ReportsRemoteDataSource(this._dio);
  final Dio _dio;

  Map<String, dynamic> _q(
    String branchId,
    DateRange r, [
    Map<String, dynamic>? extra,
  ]) => {
    'branch_id': branchId,
    'date_from': r.fromParam,
    'date_to': r.toParam,
    ...?extra,
  };

  Future<JsonMap> _get(String path, Map<String, dynamic> q) async {
    final res = await _dio.get<dynamic>(
      '/api/reports/$path/',
      queryParameters: q,
    );
    return unwrapObject(res);
  }

  Future<JsonMap> sales(String branchId, DateRange r, SalesGroupBy g) =>
      _get('sales', _q(branchId, r, {'group_by': g.name}));

  Future<JsonMap> payments(String branchId, DateRange r) =>
      _get('payments', _q(branchId, r));

  Future<JsonMap> topItems(
    String branchId,
    DateRange r,
    TopItemsSort sort,
    int limit,
  ) => _get('top-items', _q(branchId, r, {'sort': sort.name, 'limit': limit}));

  Future<JsonMap> inventory(String branchId, DateRange r) =>
      _get('inventory', _q(branchId, r));

  Future<JsonMap> purchases(String branchId, DateRange r) =>
      _get('purchases', _q(branchId, r));
}
