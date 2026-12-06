import 'package:dio/dio.dart';

import '../../../core/network/paginated.dart';
import '../domain/table_entities.dart';

class TableRemoteDataSource {
  const TableRemoteDataSource(this._dio);
  final Dio _dio;

  static DiningTable fromJson(JsonMap j) {
    final branch = j['branch'];
    return DiningTable(
      id: j['id'] as String,
      number: '${j['table_number'] ?? ''}',
      capacity: (j['capacity'] as num?)?.toInt() ?? 0,
      status: TableStatus.fromApi(j['status'] as String?),
      location: TableLocation.fromApi(j['table_location'] as String?),
      branchId: branch is Map ? '${branch['id']}' : '${j['branch_id'] ?? ''}',
    );
  }

  Future<List<DiningTable>> list(String branchId) => getAll(
    _dio,
    '/api/tables/',
    query: {'branch_id': branchId, 'ordering': 'table_number'},
    fromJson: fromJson,
  );

  Future<DiningTable> create(JsonMap body) async => fromJson(
    unwrapObject(await _dio.post<dynamic>('/api/tables/', data: body)),
  );

  Future<DiningTable> update(String id, JsonMap body) async => fromJson(
    unwrapObject(await _dio.patch<dynamic>('/api/tables/$id/', data: body)),
  );

  Future<void> delete(String id) => _dio.delete<dynamic>('/api/tables/$id/');

  /// Latest order placed on this table (the one holding it).
  Future<String?> latestOrderId(String tableId) async {
    final res = await _dio.get<JsonMap>(
      '/api/orders/',
      queryParameters: {
        'table_id': tableId,
        'ordering': '-created_at',
        'page_size': 1,
      },
    );
    final data = (res.data?['data'] as List?) ?? const [];
    if (data.isEmpty) return null;
    return (data.first as Map<String, dynamic>)['id'] as String?;
  }

  Future<void> releaseOrderTables(String orderId) =>
      _dio.post<dynamic>('/api/orders/$orderId/release-table/');
}
