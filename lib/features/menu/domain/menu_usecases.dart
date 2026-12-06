import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import 'menu_entities.dart';
import 'menu_repository.dart';

class GetMenuCategories {
  const GetMenuCategories(this._r);
  final MenuRepository _r;
  Future<Either<Failure, List<MenuCategory>>> call(
    String branchId, {
    bool refresh = false,
  }) => _r.getCategories(branchId, refresh: refresh);
}

class GetMenuItems {
  const GetMenuItems(this._r);
  final MenuRepository _r;
  Future<Either<Failure, List<MenuItem>>> call(
    String branchId, {
    bool refresh = false,
  }) => _r.getItems(branchId, refresh: refresh);
}

class GetMenuItemDetail {
  const GetMenuItemDetail(this._r);
  final MenuRepository _r;
  Future<Either<Failure, MenuItem>> call(String itemId) =>
      _r.getItemDetail(itemId);
}

class GetCombos {
  const GetCombos(this._r);
  final MenuRepository _r;
  Future<Either<Failure, List<Combo>>> call(
    String branchId, {
    bool refresh = false,
  }) => _r.getCombos(branchId, refresh: refresh);
}

class GetOffers {
  const GetOffers(this._r);
  final MenuRepository _r;
  Future<Either<Failure, List<Offer>>> call(
    String branchId, {
    bool refresh = false,
  }) => _r.getOffers(branchId, refresh: refresh);
}

class SetItemAvailability {
  const SetItemAvailability(this._r);
  final MenuRepository _r;
  Future<Either<Failure, Unit>> call(
    String branchId,
    String itemId, {
    required bool available,
  }) => _r.setItemAvailability(branchId, itemId, available: available);
}

class SaveMenuItem {
  const SaveMenuItem(this._r);
  final MenuRepository _r;

  /// [itemId] null = create.
  Future<Either<Failure, MenuItem>> call(
    String branchId,
    MenuItemDraft draft, {
    String? itemId,
  }) => itemId == null
      ? _r.createItem(branchId, draft)
      : _r.updateItem(branchId, itemId, draft);
}

class UpdateVariantPrice {
  const UpdateVariantPrice(this._r);
  final MenuRepository _r;
  Future<Either<Failure, Unit>> call(
    String branchId,
    String variantId, {
    required String basePrice,
    String? discountPrice,
  }) => _r.updateVariantPrice(
    branchId,
    variantId,
    basePrice: basePrice,
    discountPrice: discountPrice,
  );
}

class DeleteMenuItem {
  const DeleteMenuItem(this._r);
  final MenuRepository _r;
  Future<Either<Failure, Unit>> call(String branchId, String itemId) =>
      _r.deleteItem(branchId, itemId);
}

class SaveMenuCategory {
  const SaveMenuCategory(this._r);
  final MenuRepository _r;
  Future<Either<Failure, MenuCategory>> call(
    String branchId,
    MenuCategoryDraft draft, {
    String? categoryId,
  }) => categoryId == null
      ? _r.createCategory(branchId, draft)
      : _r.updateCategory(branchId, categoryId, draft);
}

class DeleteMenuCategory {
  const DeleteMenuCategory(this._r);
  final MenuRepository _r;
  Future<Either<Failure, Unit>> call(String branchId, String categoryId) =>
      _r.deleteCategory(branchId, categoryId);
}
