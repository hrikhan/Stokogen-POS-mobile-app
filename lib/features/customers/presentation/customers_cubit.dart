import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/customer_entities.dart';
import '../domain/customer_usecases.dart';

enum CustomersStatus { loading, ready, error }

class CustomersState extends Equatable {
  const CustomersState({
    this.status = CustomersStatus.loading,
    this.items = const [],
    this.query = '',
    this.page = 1,
    this.hasNext = false,
    this.loadingMore = false,
    this.refreshing = false,
    this.error,
    this.toast,
  });

  final CustomersStatus status;
  final List<Customer> items;
  final String query;
  final int page;
  final bool hasNext;
  final bool loadingMore;
  final bool refreshing;
  final String? error;
  final String? toast;

  CustomersState copyWith({
    CustomersStatus? status,
    List<Customer>? items,
    String? query,
    int? page,
    bool? hasNext,
    bool? loadingMore,
    bool? refreshing,
    String? error,
    String? toast,
  }) => CustomersState(
    status: status ?? this.status,
    items: items ?? this.items,
    query: query ?? this.query,
    page: page ?? this.page,
    hasNext: hasNext ?? this.hasNext,
    loadingMore: loadingMore ?? this.loadingMore,
    refreshing: refreshing ?? this.refreshing,
    error: error,
    toast: toast,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    query,
    page,
    hasNext,
    loadingMore,
    refreshing,
    error,
    toast,
  ];
}

class CustomersCubit extends Cubit<CustomersState> {
  CustomersCubit({required this.branchId, required SearchCustomers search})
    : _search = search,
      super(const CustomersState());

  final String branchId;
  final SearchCustomers _search;
  Timer? _debounce;
  int _seq = 0; // drops stale responses when typing fast

  Future<void> load({bool refresh = false}) async {
    final seq = ++_seq;
    final hasData = state.status == CustomersStatus.ready;
    emit(
      hasData && refresh
          ? state.copyWith(refreshing: true)
          : state.copyWith(status: CustomersStatus.loading, page: 1),
    );
    final r = await _search(branchId, search: state.query);
    if (isClosed || seq != _seq) return;
    r.fold(
      (f) => emit(
        hasData
            ? state.copyWith(refreshing: false, toast: f.message)
            : state.copyWith(status: CustomersStatus.error, error: f.message),
      ),
      (p) => emit(
        state.copyWith(
          status: CustomersStatus.ready,
          items: p.items,
          page: p.page,
          hasNext: p.hasNext,
          refreshing: false,
        ),
      ),
    );
  }

  void onQueryChanged(String q) {
    _debounce?.cancel();
    emit(state.copyWith(query: q));
    _debounce = Timer(const Duration(milliseconds: 350), load);
  }

  Future<void> loadMore() async {
    if (!state.hasNext ||
        state.loadingMore ||
        state.status != CustomersStatus.ready) {
      return;
    }
    emit(state.copyWith(loadingMore: true));
    final r = await _search(
      branchId,
      search: state.query,
      page: state.page + 1,
    );
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loadingMore: false, toast: f.message)),
      (p) => emit(
        state.copyWith(
          items: [...state.items, ...p.items],
          page: p.page,
          hasNext: p.hasNext,
          loadingMore: false,
        ),
      ),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
