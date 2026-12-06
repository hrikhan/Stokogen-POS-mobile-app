import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/overview.dart';
import '../../domain/usecases/billing_usecases.dart';

enum OverviewStatus { loading, success, error }

class OverviewState extends Equatable {
  const OverviewState({
    this.status = OverviewStatus.loading,
    this.data,
    this.error,
    this.refreshing = false,
  });
  final OverviewStatus status;
  final OverviewSummary? data;
  final String? error;
  final bool refreshing;

  @override
  List<Object?> get props => [status, data, error, refreshing];
}

class OverviewCubit extends Cubit<OverviewState> {
  OverviewCubit(this._overview) : super(const OverviewState());
  final GetOverview _overview;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const OverviewState());
    final r = await _overview();
    r.fold(
      (f) => emit(
        OverviewState(
          status: OverviewStatus.error,
          error: f.message,
          data: state.data,
        ),
      ),
      (d) => emit(OverviewState(status: OverviewStatus.success, data: d)),
    );
  }
}
