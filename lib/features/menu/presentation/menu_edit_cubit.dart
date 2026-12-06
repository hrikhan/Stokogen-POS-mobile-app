import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/menu_entities.dart';
import '../domain/menu_usecases.dart';

class MenuEditState extends Equatable {
  const MenuEditState({this.busy = false, this.error, this.done = false});
  final bool busy;
  final String? error;
  final bool done;

  @override
  List<Object?> get props => [busy, error, done];
}

/// Create/update/delete of items, categories and variant prices.
/// One instance per form/dialog; `done` tells the page to pop with `true`.
class MenuEditCubit extends Cubit<MenuEditState> {
  MenuEditCubit({
    required this.branchId,
    required SaveMenuItem saveItem,
    required DeleteMenuItem deleteItem,
    required SaveMenuCategory saveCategory,
    required DeleteMenuCategory deleteCategory,
    required UpdateVariantPrice updateVariantPrice,
  }) : _saveItem = saveItem,
       _deleteItem = deleteItem,
       _saveCategory = saveCategory,
       _deleteCategory = deleteCategory,
       _updatePrice = updateVariantPrice,
       super(const MenuEditState());

  final String branchId;
  final SaveMenuItem _saveItem;
  final DeleteMenuItem _deleteItem;
  final SaveMenuCategory _saveCategory;
  final DeleteMenuCategory _deleteCategory;
  final UpdateVariantPrice _updatePrice;

  Future<void> _run<T>(Future<dynamic> Function() op) async {
    emit(const MenuEditState(busy: true));
    final r = await op();
    emit(
      r.fold(
        (f) => MenuEditState(error: f.message as String),
        (_) => const MenuEditState(done: true),
      ),
    );
  }

  Future<void> saveItem(MenuItemDraft draft, {String? itemId}) {
    if (draft.name.trim().isEmpty ||
        draft.sku.trim().isEmpty ||
        draft.categoryId.isEmpty) {
      emit(const MenuEditState(error: 'Name, SKU and category are required.'));
      return Future.value();
    }
    if (itemId == null && (double.tryParse(draft.basePrice ?? '') ?? -1) < 0) {
      emit(const MenuEditState(error: 'Enter a valid price.'));
      return Future.value();
    }
    return _run(() => _saveItem(branchId, draft, itemId: itemId));
  }

  Future<void> deleteItem(String itemId) =>
      _run(() => _deleteItem(branchId, itemId));

  Future<void> saveCategory(MenuCategoryDraft draft, {String? categoryId}) {
    if (draft.name.trim().isEmpty) {
      emit(const MenuEditState(error: 'Category name is required.'));
      return Future.value();
    }
    return _run(() => _saveCategory(branchId, draft, categoryId: categoryId));
  }

  Future<void> deleteCategory(String categoryId) =>
      _run(() => _deleteCategory(branchId, categoryId));

  Future<void> updatePrice(
    String variantId, {
    required String basePrice,
    String? discountPrice,
  }) {
    if ((double.tryParse(basePrice) ?? -1) < 0) {
      emit(const MenuEditState(error: 'Enter a valid price.'));
      return Future.value();
    }
    final d = (discountPrice ?? '').trim();
    return _run(
      () => _updatePrice(
        branchId,
        variantId,
        basePrice: basePrice,
        discountPrice: d.isEmpty ? null : d,
      ),
    );
  }
}
