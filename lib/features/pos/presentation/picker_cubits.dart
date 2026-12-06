import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../customers/domain/customer_entities.dart';
import '../../customers/domain/customer_usecases.dart';
import '../../orders/domain/order_entities.dart';
import '../../tables/domain/table_entities.dart';
import '../../tables/domain/table_usecases.dart';

// ------------------------------------------------------------------ tables

enum PickerStatus { loading, ready, error }

class TablePickerState extends Equatable {
  const TablePickerState({
    this.status = PickerStatus.loading,
    this.tables = const [],
    this.selected = const {},
    this.error,
  });
  final PickerStatus status;
  final List<DiningTable> tables;
  final Set<String> selected;
  final String? error;

  TablePickerState copyWith({
    PickerStatus? status,
    List<DiningTable>? tables,
    Set<String>? selected,
    String? error,
  }) => TablePickerState(
    status: status ?? this.status,
    tables: tables ?? this.tables,
    selected: selected ?? this.selected,
    error: error,
  );

  @override
  List<Object?> get props => [status, tables, selected, error];
}

/// Dine-in table selection: only AVAILABLE tables (plus ones already on the
/// order being edited) can be chosen.
class TablePickerCubit extends Cubit<TablePickerState> {
  TablePickerCubit({
    required this.branchId,
    required GetTables getTables,
    Set<String> initial = const {},
  }) : _get = getTables,
       super(TablePickerState(selected: initial));

  final String branchId;
  final GetTables _get;

  Future<void> load() async {
    emit(state.copyWith(status: PickerStatus.loading));
    final r = await _get(branchId);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(status: PickerStatus.error, error: f.message)),
      (t) => emit(state.copyWith(status: PickerStatus.ready, tables: t)),
    );
  }

  bool isSelectable(DiningTable t) =>
      t.status == TableStatus.available || state.selected.contains(t.id);

  void toggle(DiningTable t) {
    if (!isSelectable(t)) return;
    final next = {...state.selected};
    if (!next.remove(t.id)) next.add(t.id);
    emit(state.copyWith(selected: next));
  }
}

// --------------------------------------------------------------- customers

OrderCustomer toOrderCustomer(Customer c) => OrderCustomer(
  id: c.id,
  name: c.fullName,
  phone: c.phone,
  loyaltyPoints: c.loyaltyPoints,
);

class CustomerPickerState extends Equatable {
  const CustomerPickerState({
    this.status = PickerStatus.loading,
    this.results = const [],
    this.query = '',
    this.creating = false,
    this.error,
  });
  final PickerStatus status;
  final List<Customer> results;
  final String query;
  final bool creating;
  final String? error;

  CustomerPickerState copyWith({
    PickerStatus? status,
    List<Customer>? results,
    String? query,
    bool? creating,
    String? error,
  }) => CustomerPickerState(
    status: status ?? this.status,
    results: results ?? this.results,
    query: query ?? this.query,
    creating: creating ?? this.creating,
    error: error,
  );

  @override
  List<Object?> get props => [status, results, query, creating, error];
}

class CustomerPickerCubit extends Cubit<CustomerPickerState> {
  CustomerPickerCubit({
    required this.branchId,
    required SearchCustomers search,
    required SaveCustomer save,
  }) : _search = search,
       _save = save,
       super(const CustomerPickerState());

  final String branchId;
  final SearchCustomers _search;
  final SaveCustomer _save;
  Timer? _debounce;
  int _seq = 0;

  Future<void> load() async {
    final seq = ++_seq;
    emit(state.copyWith(status: PickerStatus.loading));
    final r = await _search(branchId, search: state.query);
    if (isClosed || seq != _seq) return;
    r.fold(
      (f) => emit(state.copyWith(status: PickerStatus.error, error: f.message)),
      (p) => emit(state.copyWith(status: PickerStatus.ready, results: p.items)),
    );
  }

  void onQuery(String q) {
    _debounce?.cancel();
    emit(state.copyWith(query: q));
    _debounce = Timer(const Duration(milliseconds: 350), load);
  }

  /// Quick-create from the picker. Returns the new customer, or null on error.
  Future<Customer?> create({required String name, String phone = ''}) async {
    if (name.trim().isEmpty) {
      emit(state.copyWith(error: 'Enter the customer name.'));
      return null;
    }
    emit(state.copyWith(creating: true));
    final r = await _save(
      branchId,
      CustomerDraft(fullName: name.trim(), phone: phone.trim()),
    );
    if (isClosed) return null;
    return r.fold(
      (f) {
        emit(state.copyWith(creating: false, error: f.message));
        return null;
      },
      (c) {
        emit(state.copyWith(creating: false));
        return c;
      },
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
