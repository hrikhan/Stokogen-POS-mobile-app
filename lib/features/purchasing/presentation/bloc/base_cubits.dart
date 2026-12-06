import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';

// ============================ Paginated list ================================

enum PagedStatus { initial, loading, success, empty, error }

class PagedState<T> extends Equatable {
  const PagedState({
    this.status = PagedStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasNext = false,
    this.loadingMore = false,
    this.refreshing = false,
    this.error,
  });

  final PagedStatus status;
  final List<T> items;
  final int page;
  final bool hasNext;
  final bool loadingMore;
  final bool refreshing;
  final String? error;

  PagedState<T> copyWith({
    PagedStatus? status,
    List<T>? items,
    int? page,
    bool? hasNext,
    bool? loadingMore,
    bool? refreshing,
    String? error,
  }) => PagedState<T>(
    status: status ?? this.status,
    items: items ?? this.items,
    page: page ?? this.page,
    hasNext: hasNext ?? this.hasNext,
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
    loadingMore,
    refreshing,
    error,
  ];
}

/// Infinite-scroll list: initial load, pull-to-refresh, load-more, empty/error.
/// Subclasses implement [fetch]; filters live in the subclass and call [load].
abstract class PagedCubit<T> extends Cubit<PagedState<T>> {
  PagedCubit() : super(const PagedState());

  Future<Either<Failure, Paginated<T>>> fetch(int page);

  Future<void> load() async {
    emit(PagedState<T>(status: PagedStatus.loading));
    final r = await fetch(1);
    r.fold(
      (f) => emit(PagedState<T>(status: PagedStatus.error, error: f.message)),
      (p) => emit(
        PagedState(
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          hasNext: p.hasNext,
        ),
      ),
    );
  }

  /// Pull-to-refresh / realtime refetch: keeps current items visible.
  Future<void> refresh() async {
    if (state.status == PagedStatus.loading) return;
    emit(state.copyWith(refreshing: true));
    final r = await fetch(1);
    r.fold(
      (f) => emit(state.copyWith(refreshing: false, error: f.message)),
      (p) => emit(
        PagedState(
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          hasNext: p.hasNext,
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
    emit(state.copyWith(loadingMore: true));
    final next = state.page + 1;
    final r = await fetch(next);
    r.fold(
      (f) => emit(state.copyWith(loadingMore: false, error: f.message)),
      (p) => emit(
        state.copyWith(
          items: [...state.items, ...p.items],
          page: next,
          hasNext: p.hasNext,
          loadingMore: false,
        ),
      ),
    );
  }
}

// ============================ Single object / action =========================

enum LoadStatus { loading, success, failure }

class LoadState<T> extends Equatable {
  const LoadState({
    this.status = LoadStatus.loading,
    this.data,
    this.error,
    this.busy = false,
    this.actionError,
    this.completed = false,
  });

  final LoadStatus status;
  final T? data;
  final String? error;

  /// An action (save/delete/…) is in flight.
  final bool busy;

  /// Last action failure message (show once, then it is cleared by next action).
  final String? actionError;

  /// An action finished successfully and the page can close.
  final bool completed;

  LoadState<T> copyWith({
    LoadStatus? status,
    T? data,
    String? error,
    bool? busy,
    String? actionError,
    bool? completed,
    bool clearActionError = false,
  }) => LoadState<T>(
    status: status ?? this.status,
    data: data ?? this.data,
    error: error ?? this.error,
    busy: busy ?? this.busy,
    actionError: clearActionError ? null : (actionError ?? this.actionError),
    completed: completed ?? this.completed,
  );

  @override
  List<Object?> get props => [
    status,
    data,
    error,
    busy,
    actionError,
    completed,
  ];
}

/// Loads one value and runs mutating actions against it.
/// Pass [loader] = null for pure-action cubits (forms): they start `success`.
class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit(this._loader, {T? initial})
    : super(
        LoadState<T>(
          status: _loader == null ? LoadStatus.success : LoadStatus.loading,
          data: initial,
        ),
      );

  final Future<Either<Failure, T>> Function()? _loader;

  Future<void> load() async {
    final loader = _loader;
    if (loader == null) return;
    emit(state.copyWith(status: LoadStatus.loading));
    final r = await loader();
    r.fold(
      (f) => emit(state.copyWith(status: LoadStatus.failure, error: f.message)),
      (d) => emit(LoadState<T>(status: LoadStatus.success, data: d)),
    );
  }

  /// Silent refetch (keeps the screen content).
  Future<void> reload() async {
    final loader = _loader;
    if (loader == null) return;
    final r = await loader();
    r.fold(
      (_) {},
      (d) => emit(state.copyWith(status: LoadStatus.success, data: d)),
    );
  }

  /// Runs [action]; on success calls [onOk] to compute the new data
  /// (or `null` to keep) and flags `completed` when [close] is true.
  Future<bool> act<R>(
    Future<Either<Failure, R>> Function() action, {
    T? Function(R result)? onOk,
    bool close = false,
  }) async {
    if (state.busy) return false;
    emit(state.copyWith(busy: true, clearActionError: true, completed: false));
    final r = await action();
    return r.fold(
      (f) {
        emit(state.copyWith(busy: false, actionError: f.message));
        return false;
      },
      (res) {
        final next = onOk?.call(res);
        emit(state.copyWith(busy: false, data: next, completed: close));
        return true;
      },
    );
  }
}

Unit get ok => unit;
