import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/table_entities.dart';
import '../domain/table_usecases.dart';

class TableFormState extends Equatable {
  const TableFormState({this.busy = false, this.error, this.done = false});
  final bool busy;
  final String? error;
  final bool done;

  @override
  List<Object?> get props => [busy, error, done];
}

class TableFormCubit extends Cubit<TableFormState> {
  TableFormCubit(this._save, this.branchId) : super(const TableFormState());
  final SaveTable _save;
  final String branchId;

  Future<void> submit(
    String number,
    String capacity,
    TableLocation location, {
    String? tableId,
  }) async {
    final cap = int.tryParse(capacity.trim());
    if (number.trim().isEmpty) {
      emit(const TableFormState(error: 'Enter a table number.'));
      return;
    }
    if (cap == null || cap < 1) {
      emit(const TableFormState(error: 'Capacity must be at least 1.'));
      return;
    }
    emit(const TableFormState(busy: true));
    final r = await _save(
      branchId,
      TableDraft(number: number.trim(), capacity: cap, location: location),
      tableId: tableId,
    );
    emit(
      r.fold(
        (f) => TableFormState(error: f.message),
        (_) => const TableFormState(done: true),
      ),
    );
  }
}
