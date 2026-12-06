import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';

enum PagedStatus { initial, loading, success, empty, error }

class PagedState<T> extends Equatable {
  const PagedState({
    this.status = PagedStatus.initial,
    this.items = const [],
    this.page = 0,
    this.hasNext = false,
    this.total = 0,
    this.loadingMore = false,
    this.refreshing = false,
    this.error,
  });

  final PagedStatus status;
  final List<T> items;
  final int page;
  final bool hasNext;
  final int total;
  final bool loadingMore;
  final bool refreshing;
  final String? error;

  PagedState<T> copyWith({
    PagedStatus? status,
    List<T>? items,
    int? page,
    bool? hasNext,
    int? total,
    bool? loadingMore,
    bool? refreshing,
    String? error,
  }) => PagedState<T>(
    status: status ?? this.status,
    items: items ?? this.items,
    page: page ?? this.page,
    hasNext: hasNext ?? this.hasNext,
    total: total ?? this.total,
    loadingMore: loadingMore ?? this.loadingMore,
    refreshing: refreshing ?? this.refreshing,
    error: error,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    hasNext,
    total,
    loadingMore,
    refreshing,
    error,
  ];
}

typedef PageFetcher<T, F> =
    Future<Either<Failure, Paginated<T>>> Function(int page, F filter);

/// Generic paginated list state (initial/loading/success/empty/error/
/// refreshing/pagination) driven by a use-case callback and a filter object.
class PagedCubit<T, F> extends Cubit<PagedState<T>> {
  PagedCubit(this._fetch, this._filter) : super(PagedState<T>());

  final PageFetcher<T, F> _fetch;
  F _filter;
  int _token = 0;

  F get filter => _filter;

  Future<void> load() async {
    final token = ++_token;
    emit(PagedState<T>(status: PagedStatus.loading));
    final r = await _fetch(1, _filter);
    if (token != _token || isClosed) return;
    r.fold(
      (f) => emit(PagedState<T>(status: PagedStatus.error, error: f.message)),
      (p) => emit(
        PagedState<T>(
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          page: p.page,
          hasNext: p.hasNext,
          total: p.count,
        ),
      ),
    );
  }

  /// Pull-to-refresh: keeps showing the current items.
  Future<void> refresh() async {
    final token = ++_token;
    emit(state.copyWith(refreshing: true));
    final r = await _fetch(1, _filter);
    if (token != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(refreshing: false, error: f.message)),
      (p) => emit(
        PagedState<T>(
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          page: p.page,
          hasNext: p.hasNext,
          total: p.count,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasNext ||
        state.loadingMore ||
        state.status != PagedStatus.success) {
      return;
    }
    final token = _token;
    emit(state.copyWith(loadingMore: true));
    final r = await _fetch(state.page + 1, _filter);
    if (token != _token || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loadingMore: false, error: f.message)),
      (p) => emit(
        state.copyWith(
          items: [...state.items, ...p.items],
          page: p.page,
          hasNext: p.hasNext,
          total: p.count,
          loadingMore: false,
        ),
      ),
    );
  }

  Future<void> setFilter(F filter) {
    _filter = filter;
    return load();
  }
}
