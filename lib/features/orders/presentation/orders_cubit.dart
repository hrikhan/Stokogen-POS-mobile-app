import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/realtime/realtime_service.dart';
import '../domain/order_entities.dart';
import '../domain/order_usecases.dart';

enum OrdersStatus { loading, ready, error }

class OrdersState extends Equatable {
  const OrdersState({
    required this.query,
    this.status = OrdersStatus.loading,
    this.items = const [],
    this.page = 1,
    this.hasNext = false,
    this.loadingMore = false,
    this.refreshing = false,
    this.count = 0,
    this.error,
    this.toast,
  });

  final OrderQuery query;
  final OrdersStatus status;
  final List<Order> items;
  final int page;
  final bool hasNext;
  final bool loadingMore;
  final bool refreshing;
  final int count;
  final String? error;
  final String? toast;

  OrdersState copyWith({
    OrderQuery? query,
    OrdersStatus? status,
    List<Order>? items,
    int? page,
    bool? hasNext,
    bool? loadingMore,
    bool? refreshing,
    int? count,
    String? error,
    String? toast,
  }) => OrdersState(
    query: query ?? this.query,
    status: status ?? this.status,
    items: items ?? this.items,
    page: page ?? this.page,
    hasNext: hasNext ?? this.hasNext,
    loadingMore: loadingMore ?? this.loadingMore,
    refreshing: refreshing ?? this.refreshing,
    count: count ?? this.count,
    error: error,
    toast: toast,
  );

  @override
  List<Object?> get props => [
    query,
    status,
    items,
    page,
    hasNext,
    loadingMore,
    refreshing,
    count,
    error,
    toast,
  ];
}

/// Paged, filterable order list that stays fresh through realtime events.
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit({
    required String branchId,
    required GetOrders getOrders,
    required RealtimeService realtime,
  }) : _get = getOrders,
       super(OrdersState(query: OrderQuery(branchId: branchId))) {
    _subs = [
      realtime.events
          .where((e) => e.of('order'))
          .listen((_) => _scheduleRefresh()),
      realtime.reconnected.listen((_) => _scheduleRefresh()),
    ];
  }

  final GetOrders _get;
  late final List<StreamSubscription<dynamic>> _subs;
  Timer? _debounce;
  Timer? _live;
  int _seq = 0;

  void _scheduleRefresh() {
    _live?.cancel();
    _live = Timer(const Duration(milliseconds: 400), () {
      if (!isClosed && state.status == OrdersStatus.ready) load(refresh: true);
    });
  }

  Future<void> load({bool refresh = false}) async {
    final seq = ++_seq;
    final hasData = state.status == OrdersStatus.ready;
    emit(
      hasData && refresh
          ? state.copyWith(refreshing: true)
          : state.copyWith(status: OrdersStatus.loading, page: 1),
    );
    final r = await _get(state.query);
    if (isClosed || seq != _seq) return;
    r.fold(
      (f) => emit(
        hasData
            ? state.copyWith(refreshing: false, toast: f.message)
            : state.copyWith(status: OrdersStatus.error, error: f.message),
      ),
      (p) => emit(
        state.copyWith(
          status: OrdersStatus.ready,
          items: p.items,
          page: p.page,
          hasNext: p.hasNext,
          count: p.count,
          refreshing: false,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasNext ||
        state.loadingMore ||
        state.status != OrdersStatus.ready) {
      return;
    }
    emit(state.copyWith(loadingMore: true));
    final r = await _get(state.query, page: state.page + 1);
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

  void onSearch(String q) {
    _debounce?.cancel();
    emit(state.copyWith(query: state.query.copyWith(search: q)));
    _debounce = Timer(const Duration(milliseconds: 350), load);
  }

  void setPaymentFilter(PaymentStatus? s) {
    emit(
      state.copyWith(
        query: state.query.copyWith(paymentStatus: s, clearPayment: s == null),
      ),
    );
    load();
  }

  void setTypeFilter(OrderType? t) {
    emit(
      state.copyWith(
        query: state.query.copyWith(type: t, clearType: t == null),
      ),
    );
    load();
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    _live?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
