import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/report_entities.dart';

enum ReportStatus { initial, loading, success, empty, error }

class ReportState<T> extends Equatable {
  const ReportState({
    this.status = ReportStatus.initial,
    this.data,
    this.error,
    required this.range,
    this.refreshing = false,
  });

  final ReportStatus status;
  final T? data;
  final String? error;
  final DateRange range;
  final bool refreshing;

  ReportState<T> copyWith({
    ReportStatus? status,
    T? data,
    String? error,
    DateRange? range,
    bool? refreshing,
  }) => ReportState<T>(
    status: status ?? this.status,
    data: data ?? this.data,
    error: error,
    range: range ?? this.range,
    refreshing: refreshing ?? this.refreshing,
  );

  @override
  List<Object?> get props => [status, data, error, range, refreshing];
}

typedef ReportLoader<T> = Future<Either<Failure, T>> Function(DateRange range);

/// One generic cubit for every date-ranged report (sales, payments, ...).
class ReportCubit<T> extends Cubit<ReportState<T>> {
  ReportCubit({
    required ReportLoader<T> loader,
    required bool Function(T) isEmpty,
    DateRange? initial,
  }) : _loader = loader,
       _isEmpty = isEmpty,
       super(ReportState<T>(range: initial ?? DateRange.lastDays(30)));

  final ReportLoader<T> _loader;
  final bool Function(T) _isEmpty;

  Future<void> load() async {
    final hadData = state.data != null;
    emit(
      state.copyWith(
        status: hadData ? state.status : ReportStatus.loading,
        refreshing: hadData,
      ),
    );
    final r = await _loader(state.range);
    if (isClosed) return;
    r.fold(
      (f) => emit(
        state.copyWith(
          status: hadData ? ReportStatus.success : ReportStatus.error,
          error: f.message,
          refreshing: false,
        ),
      ),
      (d) => emit(
        ReportState<T>(
          status: _isEmpty(d) ? ReportStatus.empty : ReportStatus.success,
          data: d,
          range: state.range,
        ),
      ),
    );
  }

  Future<void> setRange(DateRange range) {
    if (range == state.range) return Future.value();
    emit(state.copyWith(range: range));
    return load();
  }
}
