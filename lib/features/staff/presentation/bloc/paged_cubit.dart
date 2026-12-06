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

/// Initial / loading / success / empty / error / refreshing / pagination in one place.
abstract class PagedCubit<T> extends Cubit<PagedState<T>> {
  PagedCubit() : super(const PagedState());

  Future<Either<Failure, Paginated<T>>> fetch(int page);

  Future<void> load() async {
    emit(const PagedState(status: PagedStatus.loading));
    await _first();
  }

  Future<void> refresh() async {
    if (state.status == PagedStatus.loading) return;
    emit(state.copyWith(refreshing: true));
    await _first();
  }

  Future<void> _first() async {
    final r = await fetch(1);
    if (isClosed) return;
    r.fold(
      (f) => emit(PagedState(status: PagedStatus.error, error: f.message)),
      (p) => emit(
        PagedState(
          status: p.items.isEmpty ? PagedStatus.empty : PagedStatus.success,
          items: p.items,
          page: p.page,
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
    final r = await fetch(state.page + 1);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loadingMore: false, error: f.message)),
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
}
