import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/menu_entities.dart';
import '../domain/menu_usecases.dart';

class ItemDetailState extends Equatable {
  const ItemDetailState({this.loading = true, this.item, this.error});
  final bool loading;
  final MenuItem? item;
  final String? error;

  @override
  List<Object?> get props => [loading, item, error];
}

class ItemDetailCubit extends Cubit<ItemDetailState> {
  ItemDetailCubit(this._get, this.itemId) : super(const ItemDetailState());
  final GetMenuItemDetail _get;
  final String itemId;

  Future<void> load() async {
    emit(ItemDetailState(item: state.item));
    final r = await _get(itemId);
    r.fold(
      (f) => emit(
        ItemDetailState(loading: false, item: state.item, error: f.message),
      ),
      (i) => emit(ItemDetailState(loading: false, item: i)),
    );
  }
}
