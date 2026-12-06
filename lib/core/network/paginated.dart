import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

/// A page of results from the paginated envelope.
class Paginated<T> extends Equatable {
  const Paginated({
    required this.items,
    required this.count,
    required this.page,
    required this.hasNext,
  });

  const Paginated.empty()
    : this(items: const [], count: 0, page: 1, hasNext: false);

  final List<T> items;
  final int count;
  final int page;
  final bool hasNext;

  @override
  List<Object?> get props => [items, count, page, hasNext];
}

typedef JsonMap = Map<String, dynamic>;

/// GET a paginated endpoint and map items.
Future<Paginated<T>> getPage<T>(
  Dio dio,
  String path, {
  int page = 1,
  int pageSize = 20,
  JsonMap? query,
  required T Function(JsonMap json) fromJson,
}) async {
  final res = await dio.get<JsonMap>(
    path,
    queryParameters: {'page': page, 'page_size': pageSize, ...?query},
  );
  final body = res.data!;
  final list = (body['data'] as List? ?? const []).cast<JsonMap>();
  return Paginated<T>(
    items: list.map(fromJson).toList(),
    count: (body['count'] as num?)?.toInt() ?? list.length,
    page: (body['current_page'] as num?)?.toInt() ?? page,
    hasNext: body['next'] != null,
  );
}

/// Fetch every page (pickers: menu, tables, categories). Uses page_size=100.
Future<List<T>> getAll<T>(
  Dio dio,
  String path, {
  JsonMap? query,
  required T Function(JsonMap json) fromJson,
}) async {
  final out = <T>[];
  var page = 1;
  while (true) {
    final p = await getPage<T>(
      dio,
      path,
      page: page,
      pageSize: 100,
      query: query,
      fromJson: fromJson,
    );
    out.addAll(p.items);
    if (!p.hasNext) break;
    page++;
  }
  return out;
}

/// Unwraps `{"success":..,"data":{..}}`; falls back to the raw body.
JsonMap unwrapObject(Response<dynamic> res) {
  final body = res.data;
  if (body is Map<String, dynamic>) {
    final d = body['data'];
    if (d is Map<String, dynamic>) return d;
    return body;
  }
  return <String, dynamic>{};
}

/// Parse API decimal strings ("350.00") safely. Money is kept as String in
/// requests; use this only for display/calculation.
double toNum(Object? v) =>
    v == null ? 0 : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0);
