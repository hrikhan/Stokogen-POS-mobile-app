import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../customers/domain/customer_entities.dart';
import '../../customers/domain/customer_usecases.dart';

class CustomerPickerState extends Equatable {
  const CustomerPickerState({
    this.loading = true,
    this.results = const [],
    this.error,
    this.creating = false,
    this.created,
  });
  final bool loading;
  final List<Customer> results;
  final String? error;
  final bool creating;
  final Customer? created;

  @override
  List<Object?> get props => [loading, results, error, creating, created];
}

/// Search existing customers (debounced) or quick-create one.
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
  String _query = '';

  void load() => _run('');

  void onQuery(String q) {
    _query = q;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(q));
  }

  Future<void> _run(String q) async {
    emit(CustomerPickerState(loading: true, results: state.results));
    final r = await _search(branchId, search: q.trim());
    if (isClosed || q != _query && q.isNotEmpty) return;
    r.fold(
      (f) => emit(CustomerPickerState(loading: false, error: f.message)),
      (p) => emit(CustomerPickerState(loading: false, results: p.items)),
    );
  }

  Future<void> create(String name, String phone) async {
    if (name.trim().isEmpty) {
      emit(
        CustomerPickerState(
          results: state.results,
          loading: false,
          error: 'Enter the customer name.',
        ),
      );
      return;
    }
    emit(
      CustomerPickerState(
        results: state.results,
        loading: false,
        creating: true,
      ),
    );
    final r = await _save(
      branchId,
      CustomerDraft(fullName: name.trim(), phone: phone.trim()),
    );
    if (isClosed) return;
    r.fold(
      (f) => emit(
        CustomerPickerState(
          results: state.results,
          loading: false,
          error: f.message,
        ),
      ),
      (c) => emit(
        CustomerPickerState(results: state.results, loading: false, created: c),
      ),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
