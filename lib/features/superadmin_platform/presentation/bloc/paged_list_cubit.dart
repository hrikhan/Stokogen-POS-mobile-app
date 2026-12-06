import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';

enum PagedStatus { initial, loading, success, empty, error }

/// One-shot message for a snackbar. [id] makes every instance distinct.
class Feedback extends Equatable {
  const Feedback(this.id, this.message, {this.isError = false});
  final int id;
  final String message;
  final bool isError;

  @override
  List<Object?> get props => [id, message, isError];
}

class PagedState<T> extends Equatable {
  const PagedState({
    this.status = PagedStatus.initial,
    this.items = const [],
    this.page = 1,
    this.hasNext = false,
    this.loadingMore = false,
    this.refreshing = false,
    this.mutating = false,
    this.search = '',
    this.filters = const {},
    this.error,
    this.feedback,
  });

  final PagedStatus status;
  final List<T> items;
  final int page;
  final bool hasNext;
  final bool loadingMore;
  final bool refreshing;
  final bool mutating;
  final String search;
  final Map<String, String> filters;
  final String? error;
  final Feedback? feedback;

  PagedState<T> copyWith({
    PagedStatus? status,
    List<T>? items,
    int? page,
    bool? hasNext,
    bool? loadingMore,
    bool? refreshing,
    bool? mutating,
    String? search,
    Map<String, String>? filters,
    String? error,
    Feedback? feedback,
  }) => PagedState<T>(
    status: status ?? this.status,
    items: items ?? this.items,
    page: page ?? this.page,
    hasNext: hasNext ?? this.hasNext,
    loadingMore: loadingMore ?? this.loadingMore,
    refreshing: refreshing ?? this.refreshing,
    mutating: mutating ?? this.mutating,
    search: search ?? this.search,
    filters: filters ?? this.filters,
    error: error,
    feedback: feedback ?? this.feedback,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    hasNext,
    loadingMore,
    refreshing,
    mutating,
    search,
    filters,
    error,
    feedback,
  ];
}

typedef PageLoader<T> =
    Future<Either<Failure, Paginated<T>>> Function(
      int page,
      String? search,
      Map<String, String> filters,
    );

/// Generic paginated list: initial load, search/filter, pull-to-refresh,
/// infinite scroll, and mutations that refresh the list on success.
class PagedListCubit<T> extends Cubit<PagedState<T>> {
  PagedListCubit(this._loader) : super(PagedState<T>());
  final PageLoader<T> _loader;
  int _feedbackId = 0;

  Feedback _fb(String m, {bool error = false}) =>
      Feedback(++_feedbackId, m, isError: error);

  Future<void> load({bool refresh = false}) async {
    emit(
      state.copyWith(
        status: refresh && state.items.isNotEmpty
            ? state.status
            : PagedStatus.loading,
        refreshing: refresh && state.items.isNotEmpty,
        page: 1,
      ),
    );
    final r = await _loader(1, state.search, state.filters);
    r.fold(
      (f) => emit(
        state.copyWith(
          status: state.items.isEmpty || !refresh
              ? PagedStatus.error
              : state.status,
          refreshing: false,
          error: f.message,
          feedback: state.items.isNotEmpty ? _fb(f.message, error: true) : null,
        ),
      ),
      (p) => emit(
        state.copyWith(
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          page: p.page,
          hasNext: p.hasNext,
          refreshing: false,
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
    final r = await _loader(state.page + 1, state.search, state.filters);
    r.fold(
      (f) => emit(
        state.copyWith(
          loadingMore: false,
          feedback: _fb(f.message, error: true),
        ),
      ),
      (p) => emit(
        state.copyWith(
          loadingMore: false,
          items: [...state.items, ...p.items],
          page: p.page,
          hasNext: p.hasNext,
        ),
      ),
    );
  }

  Future<void> setSearch(String q) {
    if (q == state.search) return Future.value();
    emit(state.copyWith(search: q));
    return load();
  }

  Future<void> setFilter(String key, String? value) {
    final next = {...state.filters};
    if (value == null || value.isEmpty) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    emit(state.copyWith(filters: next));
    return load();
  }

  /// Runs a write; shows [success] and refreshes on success, or the error.
  /// Returns whether it succeeded (so a form sheet can close).
  Future<bool> mutate(
    Future<Either<Failure, Object?>> Function() action, {
    required String success,
  }) async {
    emit(state.copyWith(mutating: true));
    final r = await action();
    final ok = r.isRight();
    emit(
      state.copyWith(
        mutating: false,
        feedback: _fb(r.fold((f) => f.message, (_) => success), error: !ok),
      ),
    );
    if (ok) await load(refresh: true);
    return ok;
  }
}
