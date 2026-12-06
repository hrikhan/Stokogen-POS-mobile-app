import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../menu/domain/menu_entities.dart';
import '../../menu/domain/menu_usecases.dart';

enum PosMenuStatus { loading, ready, error }

/// Pseudo category id for the combos tab.
const kCombosCategory = '__combos__';

class PosMenuState extends Equatable {
  const PosMenuState({
    this.status = PosMenuStatus.loading,
    this.categories = const [],
    this.items = const [],
    this.combos = const [],
    this.offers = const [],
    this.categoryId,
    this.query = '',
    this.error,
  });

  final PosMenuStatus status;
  final List<MenuCategory> categories;
  final List<MenuItem> items;
  final List<Combo> combos;
  final List<Offer> offers;

  /// null = all items, [kCombosCategory] = combos.
  final String? categoryId;
  final String query;
  final String? error;

  bool get showingCombos => categoryId == kCombosCategory;

  List<MenuItem> get visibleItems {
    final q = query.trim().toLowerCase();
    return items.where((i) {
      if (!i.isActive) return false;
      if (categoryId != null &&
          categoryId != kCombosCategory &&
          i.categoryId != categoryId) {
        return false;
      }
      if (q.isNotEmpty &&
          !i.name.toLowerCase().contains(q) &&
          !i.sku.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  List<Combo> get visibleCombos {
    final q = query.trim().toLowerCase();
    return combos
        .where(
          (c) => c.isActive && (q.isEmpty || c.name.toLowerCase().contains(q)),
        )
        .toList();
  }

  List<Offer> get runningOffers {
    final now = DateTime.now();
    return offers.where((o) => o.isRunningAt(now)).toList();
  }

  PosMenuState copyWith({
    PosMenuStatus? status,
    List<MenuCategory>? categories,
    List<MenuItem>? items,
    List<Combo>? combos,
    List<Offer>? offers,
    String? categoryId,
    bool clearCategory = false,
    String? query,
    String? error,
  }) => PosMenuState(
    status: status ?? this.status,
    categories: categories ?? this.categories,
    items: items ?? this.items,
    combos: combos ?? this.combos,
    offers: offers ?? this.offers,
    categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    query: query ?? this.query,
    error: error,
  );

  @override
  List<Object?> get props => [
    status,
    categories,
    items,
    combos,
    offers,
    categoryId,
    query,
    error,
  ];
}

/// Menu for the POS, via the menu feature's cached use cases.
class PosMenuCubit extends Cubit<PosMenuState> {
  PosMenuCubit({
    required this.branchId,
    required GetMenuCategories getCategories,
    required GetMenuItems getItems,
    required GetCombos getCombos,
    required GetOffers getOffers,
  }) : _cats = getCategories,
       _items = getItems,
       _combos = getCombos,
       _offers = getOffers,
       super(const PosMenuState());

  final String branchId;
  final GetMenuCategories _cats;
  final GetMenuItems _items;
  final GetCombos _combos;
  final GetOffers _offers;

  Future<void> load({bool refresh = false}) async {
    if (!refresh) emit(state.copyWith(status: PosMenuStatus.loading));
    final res = await Future.wait([
      _cats(branchId, refresh: refresh),
      _items(branchId, refresh: refresh),
      _combos(branchId, refresh: refresh),
      _offers(branchId, refresh: refresh),
    ]);
    if (isClosed) return;
    final cats = res[0].fold<List<MenuCategory>?>(
      (_) => null,
      (v) => v as List<MenuCategory>,
    );
    final items = res[1].fold<List<MenuItem>?>(
      (_) => null,
      (v) => v as List<MenuItem>,
    );
    if (cats == null || items == null) {
      final msg =
          res[0].fold<String?>((f) => f.message, (_) => null) ??
          res[1].fold<String?>((f) => f.message, (_) => null);
      emit(
        state.copyWith(
          status: PosMenuStatus.error,
          error: msg ?? 'Could not load the menu.',
        ),
      );
      return;
    }
    // Combos/offers are optional: an empty list is fine and failures are non-fatal.
    emit(
      state.copyWith(
        status: PosMenuStatus.ready,
        categories: [...cats.where((c) => c.isActive)]
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)),
        items: items,
        combos: res[2].fold((_) => const <Combo>[], (v) => v as List<Combo>),
        offers: res[3].fold((_) => const <Offer>[], (v) => v as List<Offer>),
      ),
    );
  }

  void selectCategory(String? id) =>
      emit(state.copyWith(categoryId: id, clearCategory: id == null));
  void search(String q) => emit(state.copyWith(query: q));
}
