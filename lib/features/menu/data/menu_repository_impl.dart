import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/guard.dart';
import '../domain/menu_entities.dart';
import '../domain/menu_repository.dart';
import 'menu_remote_data_source.dart';

/// Repository with an in-memory per-branch cache (menu rarely changes and is
/// read on every POS open). Any write invalidates that branch's cache.
class MenuRepositoryImpl implements MenuRepository {
  MenuRepositoryImpl(this._remote);
  final MenuRemoteDataSource _remote;

  final _categories = <String, List<MenuCategory>>{};
  final _items = <String, List<MenuItem>>{};
  final _combos = <String, List<Combo>>{};
  final _offers = <String, List<Offer>>{};

  void _invalidate(String branchId) {
    _categories.remove(branchId);
    _items.remove(branchId);
    _combos.remove(branchId);
    _offers.remove(branchId);
  }

  Future<Either<Failure, List<T>>> _cached<T>(
    Map<String, List<T>> cache,
    String branchId,
    bool refresh,
    Future<List<T>> Function() load,
  ) async {
    final hit = cache[branchId];
    if (!refresh && hit != null) return Right(hit);
    return guardCall(() async => cache[branchId] = await load());
  }

  @override
  Future<Either<Failure, List<MenuCategory>>> getCategories(
    String branchId, {
    bool refresh = false,
  }) => _cached(
    _categories,
    branchId,
    refresh,
    () => _remote.categories(branchId),
  );

  @override
  Future<Either<Failure, List<MenuItem>>> getItems(
    String branchId, {
    bool refresh = false,
  }) => _cached(_items, branchId, refresh, () => _remote.items(branchId));

  @override
  Future<Either<Failure, List<Combo>>> getCombos(
    String branchId, {
    bool refresh = false,
  }) => _cached(_combos, branchId, refresh, () => _remote.combos(branchId));

  @override
  Future<Either<Failure, List<Offer>>> getOffers(
    String branchId, {
    bool refresh = false,
  }) => _cached(_offers, branchId, refresh, () => _remote.offers(branchId));

  @override
  Future<Either<Failure, MenuItem>> getItemDetail(String itemId) =>
      guardCall(() => _remote.item(itemId));

  @override
  Future<Either<Failure, Unit>> setItemAvailability(
    String branchId,
    String itemId, {
    required bool available,
  }) => guardCall(() async {
    await _remote.patchItem(itemId, {'is_available': available});
    _invalidate(branchId);
    return unit;
  });

  @override
  Future<Either<Failure, MenuItem>> createItem(
    String branchId,
    MenuItemDraft d,
  ) => guardCall(() async {
    final created = await _remote.createItem({
      'category_id': d.categoryId,
      'name': d.name,
      'sku': d.sku,
      'description': d.description,
      'preparation_time': ?d.preparationTime,
      'is_available': d.isAvailable,
      'is_active': d.isActive,
      'is_featured': d.isFeatured,
    });
    if (d.basePrice != null && d.basePrice!.isNotEmpty) {
      await _remote.createVariant({
        'food_item_id': created.id,
        'name': 'Regular',
        'sku': '${d.sku}-R',
        'base_price': d.basePrice,
        'is_default': true,
        'is_available': true,
      });
    }
    _invalidate(branchId);
    return created;
  });

  @override
  Future<Either<Failure, MenuItem>> updateItem(
    String branchId,
    String itemId,
    MenuItemDraft d,
  ) => guardCall(() async {
    final updated = await _remote.updateItem(itemId, {
      'category_id': d.categoryId,
      'name': d.name,
      'sku': d.sku,
      'description': d.description,
      'preparation_time': ?d.preparationTime,
      'is_available': d.isAvailable,
      'is_active': d.isActive,
      'is_featured': d.isFeatured,
    });
    _invalidate(branchId);
    return updated;
  });

  @override
  Future<Either<Failure, Unit>> updateVariantPrice(
    String branchId,
    String variantId, {
    required String basePrice,
    String? discountPrice,
  }) => guardCall(() async {
    await _remote.patchVariant(variantId, {
      'base_price': basePrice,
      'discount_price': discountPrice,
    });
    _invalidate(branchId);
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> deleteItem(String branchId, String itemId) =>
      guardCall(() async {
        await _remote.deleteItem(itemId);
        _invalidate(branchId);
        return unit;
      });

  @override
  Future<Either<Failure, MenuCategory>> createCategory(
    String branchId,
    MenuCategoryDraft d,
  ) => guardCall(() async {
    final c = await _remote.createCategory({
      'branch_id': branchId,
      'name': d.name,
      'description': d.description,
      'sort_order': d.sortOrder,
      'is_active': d.isActive,
    });
    _invalidate(branchId);
    return c;
  });

  @override
  Future<Either<Failure, MenuCategory>> updateCategory(
    String branchId,
    String categoryId,
    MenuCategoryDraft d,
  ) => guardCall(() async {
    final c = await _remote.updateCategory(categoryId, {
      'name': d.name,
      'description': d.description,
      'sort_order': d.sortOrder,
      'is_active': d.isActive,
    });
    _invalidate(branchId);
    return c;
  });

  @override
  Future<Either<Failure, Unit>> deleteCategory(
    String branchId,
    String categoryId,
  ) => guardCall(() async {
    await _remote.deleteCategory(categoryId);
    _invalidate(branchId);
    return unit;
  });
}
