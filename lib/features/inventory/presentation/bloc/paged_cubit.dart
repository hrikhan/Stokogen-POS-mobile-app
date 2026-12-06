import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';

typedef PageLoader<T> =
    Future<Either<Failure, Paginated<T>>> Function(int page, String? search);

enum PagedStatus { initial, loading, success, empty, error }

class PagedState<T> extends Equatable {
  const PagedState({
    this.status = PagedStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasNext = false,
    this.refreshing = false,
    this.paginating = false,
    this.error,
    this.search,
  });

  final PagedStatus status;
  final List<T> items;
  final int page;
  final bool hasNext;
  final bool refreshing;
  final bool paginating;
  final String? error;
  final String? search;

  PagedState<T> copyWith({
    PagedStatus? status,
    List<T>? items,
    int? page,
    bool? hasNext,
    bool? refreshing,
    bool? paginating,
    String? error,
    String? search,
    bool clearSearch = false,
  }) => PagedState<T>(
    status: status ?? this.status,
    items: items ?? this.items,
    page: page ?? this.page,
    hasNext: hasNext ?? this.hasNext,
    refreshing: refreshing ?? this.refreshing,
    paginating: paginating ?? this.paginating,
    error: error,
    search: clearSearch ? null : (search ?? this.search),
  );

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    hasNext,
    refreshing,
    paginating,
    error,
    search,
  ];
}

/// Reusable cubit for every paginated list (initial / loading / success /
/// empty / error / refreshing / paginating). Data comes from a use case closure.
class PagedCubit<T> extends Cubit<PagedState<T>> {
  PagedCubit(this._loader) : super(PagedState<T>());
  final PageLoader<T> _loader;
  int _gen = 0; // drops stale responses after a new search/refresh

  Future<void> load() async {
    final gen = ++_gen;
    emit(
      state.copyWith(
        status: PagedStatus.loading,
        items: const [],
        page: 1,
        hasNext: false,
      ),
    );
    final r = await _loader(1, state.search);
    if (gen != _gen || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(status: PagedStatus.error, error: f.message)),
      (p) => emit(
        state.copyWith(
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          page: 1,
          hasNext: p.hasNext,
        ),
      ),
    );
  }

  Future<void> refresh() async {
    final gen = ++_gen;
    emit(state.copyWith(refreshing: true));
    final r = await _loader(1, state.search);
    if (gen != _gen || isClosed) return;
    r.fold(
      (f) => emit(
        state.copyWith(
          refreshing: false,
          status: state.items.isEmpty ? PagedStatus.error : null,
          error: f.message,
        ),
      ),
      (p) => emit(
        state.copyWith(
          refreshing: false,
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          page: 1,
          hasNext: p.hasNext,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasNext ||
        state.paginating ||
        state.status != PagedStatus.success) {
      return;
    }
    final gen = _gen;
    emit(state.copyWith(paginating: true));
    final next = state.page + 1;
    final r = await _loader(next, state.search);
    if (gen != _gen || isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(paginating: false, error: f.message)),
      (p) => emit(
        state.copyWith(
          paginating: false,
          items: [...state.items, ...p.items],
          page: next,
          hasNext: p.hasNext,
        ),
      ),
    );
  }

  Future<void> search(String? q) {
    final query = (q ?? '').trim();
    emit(
      state.copyWith(
        search: query.isEmpty ? null : query,
        clearSearch: query.isEmpty,
      ),
    );
    return load();
  }
}
