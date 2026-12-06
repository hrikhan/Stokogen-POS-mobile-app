import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import 'menu_entities.dart';

/// Menu contract. POS (and any other feature) depends on this, never on data.
abstract interface class MenuRepository {
  /// Categories of a branch. Cached in memory per branch; [refresh] bypasses.
  Future<Either<Failure, List<MenuCategory>>> getCategories(
    String branchId, {
    bool refresh = false,
  });

  /// All items of a branch (variants/addons/modifier groups embedded).
  Future<Either<Failure, List<MenuItem>>> getItems(
    String branchId, {
    bool refresh = false,
  });

  Future<Either<Failure, MenuItem>> getItemDetail(String itemId);
  Future<Either<Failure, List<Combo>>> getCombos(
    String branchId, {
    bool refresh = false,
  });
  Future<Either<Failure, List<Offer>>> getOffers(
    String branchId, {
    bool refresh = false,
  });

  // Admin / manager
  Future<Either<Failure, Unit>> setItemAvailability(
    String branchId,
    String itemId, {
    required bool available,
  });
  Future<Either<Failure, MenuItem>> createItem(
    String branchId,
    MenuItemDraft draft,
  );
  Future<Either<Failure, MenuItem>> updateItem(
    String branchId,
    String itemId,
    MenuItemDraft draft,
  );
  Future<Either<Failure, Unit>> updateVariantPrice(
    String branchId,
    String variantId, {
    required String basePrice,
    String? discountPrice,
  });
  Future<Either<Failure, Unit>> deleteItem(String branchId, String itemId);

  Future<Either<Failure, MenuCategory>> createCategory(
    String branchId,
    MenuCategoryDraft draft,
  );
  Future<Either<Failure, MenuCategory>> updateCategory(
    String branchId,
    String categoryId,
    MenuCategoryDraft draft,
  );
  Future<Either<Failure, Unit>> deleteCategory(
    String branchId,
    String categoryId,
  );
}
