import 'package:dio/dio.dart';

import '../../../core/network/paginated.dart';
import '../domain/menu_entities.dart';
import 'menu_models.dart';

class MenuRemoteDataSource {
  const MenuRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<MenuCategory>> categories(String branchId) => getAll(
    _dio,
    '/api/menu-categories/',
    query: {'branch_id': branchId},
    fromJson: MenuModels.category,
  );

  Future<List<MenuItem>> items(String branchId) => getAll(
    _dio,
    '/api/menu-items/',
    query: {'branch_id': branchId},
    fromJson: MenuModels.item,
  );

  Future<MenuItem> item(String id) async => MenuModels.item(
    unwrapObject(await _dio.get<dynamic>('/api/menu-items/$id/')),
  );

  Future<List<Combo>> combos(String branchId) => getAll(
    _dio,
    '/api/combo-meals/',
    query: {'branch_id': branchId},
    fromJson: MenuModels.combo,
  );

  Future<List<Offer>> offers(String branchId) => getAll(
    _dio,
    '/api/offers/',
    query: {'branch_id': branchId},
    fromJson: MenuModels.offer,
  );

  Future<void> patchItem(String id, JsonMap body) =>
      _dio.patch<dynamic>('/api/menu-items/$id/', data: body);

  Future<MenuItem> createItem(JsonMap body) async => MenuModels.item(
    unwrapObject(await _dio.post<dynamic>('/api/menu-items/', data: body)),
  );

  Future<MenuItem> updateItem(String id, JsonMap body) async => MenuModels.item(
    unwrapObject(await _dio.patch<dynamic>('/api/menu-items/$id/', data: body)),
  );

  Future<void> createVariant(JsonMap body) =>
      _dio.post<dynamic>('/api/menu-item-variants/', data: body);

  Future<void> patchVariant(String id, JsonMap body) =>
      _dio.patch<dynamic>('/api/menu-item-variants/$id/', data: body);

  Future<void> deleteItem(String id) =>
      _dio.delete<dynamic>('/api/menu-items/$id/');

  Future<MenuCategory> createCategory(JsonMap body) async =>
      MenuModels.category(
        unwrapObject(
          await _dio.post<dynamic>('/api/menu-categories/', data: body),
        ),
      );

  Future<MenuCategory> updateCategory(String id, JsonMap body) async =>
      MenuModels.category(
        unwrapObject(
          await _dio.patch<dynamic>('/api/menu-categories/$id/', data: body),
        ),
      );

  Future<void> deleteCategory(String id) =>
      _dio.delete<dynamic>('/api/menu-categories/$id/');
}
