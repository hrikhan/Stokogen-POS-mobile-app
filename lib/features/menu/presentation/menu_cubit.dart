import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/menu_entities.dart';
import '../domain/menu_usecases.dart';

enum MenuStatus { initial, loading, ready, error }

class MenuState extends Equatable {
  const MenuState({
    this.status = MenuStatus.initial,
    this.categories = const [],
    this.items = const [],
    this.selectedCategoryId,
    this.query = '',
    this.refreshing = false,
    this.updatingIds = const {},
    this.error,
    this.toast,
  });

  final MenuStatus status;
  final List<MenuCategory> categories;
  final List<MenuItem> items;
  final String? selectedCategoryId;
  final String query;
  final bool refreshing;
  final Set<String> updatingIds;
  final String? error;

  /// One-shot message (failed toggle etc). Cleared on the next emit.
  final String? toast;

  List<MenuItem> get visibleItems {
    final q = query.trim().toLowerCase();
    return items.where((i) {
      if (selectedCategoryId != null && i.categoryId != selectedCategoryId) {
        return false;
      }
      if (q.isEmpty) return true;
      return i.name.toLowerCase().contains(q) ||
          i.sku.toLowerCase().contains(q);
    }).toList();
  }

  bool get isEmpty => status == MenuStatus.ready && items.isEmpty;

  MenuState copyWith({
    MenuStatus? status,
    List<MenuCategory>? categories,
    List<MenuItem>? items,
    String? selectedCategoryId,
    bool clearCategory = false,
    String? query,
    bool? refreshing,
    Set<String>? updatingIds,
    String? error,
    String? toast,
  }) => MenuState(
    status: status ?? this.status,
    categories: categories ?? this.categories,
    items: items ?? this.items,
    selectedCategoryId: clearCategory
        ? null
        : (selectedCategoryId ?? this.selectedCategoryId),
    query: query ?? this.query,
    refreshing: refreshing ?? this.refreshing,
    updatingIds: updatingIds ?? this.updatingIds,
    error: error,
    toast: toast,
  );

  @override
  List<Object?> get props => [
    status,
    categories,
    items,
    selectedCategoryId,
    query,
    refreshing,
    updatingIds,
    error,
    toast,
  ];
}

class MenuCubit extends Cubit<MenuState> {
  MenuCubit({
    required this.branchId,
    required GetMenuCategories getCategories,
    required GetMenuItems getItems,
    required SetItemAvailability setAvailability,
  }) : _getCategories = getCategories,
       _getItems = getItems,
       _setAvailability = setAvailability,
       super(const MenuState());

  final String branchId;
  final GetMenuCategories _getCategories;
  final GetMenuItems _getItems;
  final SetItemAvailability _setAvailability;

  Future<void> load({bool refresh = false}) async {
    final hasData = state.status == MenuStatus.ready;
    emit(
      hasData
          ? state.copyWith(refreshing: true)
          : state.copyWith(status: MenuStatus.loading),
    );

    final catsFuture = _getCategories(branchId, refresh: refresh);
    final itemsFuture = _getItems(branchId, refresh: refresh);
    final cats = await catsFuture;
    final items = await itemsFuture;

    final failure =
        cats.fold((f) => f, (_) => null) ?? items.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(
        hasData
            ? state.copyWith(refreshing: false, toast: failure.message)
            : state.copyWith(status: MenuStatus.error, error: failure.message),
      );
      return;
    }
    emit(
      state.copyWith(
        status: MenuStatus.ready,
        refreshing: false,
        categories: cats.getOrElse(() => const <MenuCategory>[]),
        items: items.getOrElse(() => const <MenuItem>[]),
      ),
    );
  }

  Future<void> refresh() => load(refresh: true);

  void selectCategory(String? id) => emit(
    id == null
        ? state.copyWith(clearCategory: true)
        : state.copyWith(selectedCategoryId: id),
  );

  void search(String q) => emit(state.copyWith(query: q));

  /// Optimistic sold-out toggle; reverts on failure.
  Future<void> toggleAvailability(MenuItem item) async {
    final target = !item.isAvailable;
    final before = state.items;
    emit(
      state.copyWith(
        items: [
          for (final i in before)
            i.id == item.id ? _withAvailable(i, target) : i,
        ],
        updatingIds: {...state.updatingIds, item.id},
      ),
    );
    final r = await _setAvailability(branchId, item.id, available: target);
    final ids = {...state.updatingIds}..remove(item.id);
    r.fold(
      (f) => emit(
        state.copyWith(items: before, updatingIds: ids, toast: f.message),
      ),
      (_) => emit(state.copyWith(updatingIds: ids)),
    );
  }

  MenuItem _withAvailable(MenuItem i, bool v) => MenuItem(
    id: i.id,
    name: i.name,
    categoryId: i.categoryId,
    categoryName: i.categoryName,
    sku: i.sku,
    isAvailable: v,
    isActive: i.isActive,
    isFeatured: i.isFeatured,
    description: i.description,
    imageUrl: i.imageUrl,
    preparationTime: i.preparationTime,
    variants: i.variants,
    addons: i.addons,
    modifierGroups: i.modifierGroups,
  );
}
