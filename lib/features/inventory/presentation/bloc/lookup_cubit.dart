import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/inventory_entities.dart';
import '../../domain/usecases/inventory_usecases.dart';

enum LookupStatus { loading, ready, error }

class LookupState extends Equatable {
  const LookupState({
    this.status = LookupStatus.loading,
    this.ingredients = const [],
    this.warehouses = const [],
    this.units = const [],
    this.categories = const [],
    this.error,
  });
  final LookupStatus status;
  final List<Ingredient> ingredients;
  final List<Warehouse> warehouses;
  final List<IngredientUnit> units;
  final List<IngredientCategory> categories;
  final String? error;

  Ingredient? ingredient(String id) =>
      ingredients.where((i) => i.id == id).firstOrNull;
  Warehouse? warehouse(String id) =>
      warehouses.where((w) => w.id == id).firstOrNull;

  @override
  List<Object?> get props => [
    status,
    ingredients,
    warehouses,
    units,
    categories,
    error,
  ];
}

/// Reference data for pickers and for resolving names when the API returns ids only.
class LookupCubit extends Cubit<LookupState> {
  LookupCubit({
    required GetAllIngredients ingredients,
    required GetAllWarehouses warehouses,
    required GetAllUnits units,
    required GetAllCategories categories,
  }) : _ing = ingredients,
       _wh = warehouses,
       _units = units,
       _cats = categories,
       super(const LookupState());

  final GetAllIngredients _ing;
  final GetAllWarehouses _wh;
  final GetAllUnits _units;
  final GetAllCategories _cats;

  /// [branchId] limits warehouses; pass null for all branches (transfers).
  Future<void> load({String? branchId}) async {
    emit(const LookupState());
    final results = await Future.wait([
      _ing(),
      _wh(branchId: branchId),
      _units(),
      _cats(),
    ]);
    if (isClosed) return;
    final err = results
        .map((r) => r.fold<String?>((f) => f.message, (_) => null))
        .whereType<String>()
        .firstOrNull;
    if (err != null) {
      emit(LookupState(status: LookupStatus.error, error: err));
      return;
    }
    emit(
      LookupState(
        status: LookupStatus.ready,
        ingredients: results[0].getOrElse(() => []) as List<Ingredient>,
        warehouses: results[1].getOrElse(() => []) as List<Warehouse>,
        units: results[2].getOrElse(() => []) as List<IngredientUnit>,
        categories: results[3].getOrElse(() => []) as List<IngredientCategory>,
      ),
    );
  }
}
