import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../reports/domain/entities/report_entities.dart';
import '../../../reports/domain/usecases/report_usecases.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/usecases/get_dashboard.dart';

enum DashboardStatus { loading, success, error }

class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.loading,
    this.summary,
    this.sales,
    this.salesError,
    this.error,
    required this.range,
    this.refreshing = false,
    this.salesLoading = false,
  });

  final DashboardStatus status;
  final DashboardSummary? summary;
  final SalesReport? sales;
  final String? salesError;
  final String? error;
  final DateRange range;
  final bool refreshing;
  final bool salesLoading;

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardSummary? summary,
    SalesReport? sales,
    String? salesError,
    String? error,
    DateRange? range,
    bool? refreshing,
    bool? salesLoading,
    bool clearSalesError = false,
  }) => DashboardState(
    status: status ?? this.status,
    summary: summary ?? this.summary,
    sales: sales ?? this.sales,
    salesError: clearSalesError ? null : (salesError ?? this.salesError),
    error: error,
    range: range ?? this.range,
    refreshing: refreshing ?? this.refreshing,
    salesLoading: salesLoading ?? this.salesLoading,
  );

  @override
  List<Object?> get props => [
    status,
    summary,
    sales,
    salesError,
    error,
    range,
    refreshing,
    salesLoading,
  ];
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({
    required this.branchId,
    required GetDashboard getDashboard,
    required GetSalesReport getSales,
  }) : _getDashboard = getDashboard,
       _getSales = getSales,
       super(DashboardState(range: DateRange.lastDays(7)));

  final String branchId;
  final GetDashboard _getDashboard;
  final GetSalesReport _getSales;

  /// Initial load and pull-to-refresh / realtime refetch (keeps old data on screen).
  Future<void> load() async {
    final hasData = state.summary != null;
    emit(
      state.copyWith(
        status: hasData ? DashboardStatus.success : DashboardStatus.loading,
        refreshing: hasData,
      ),
    );
    // Start both requests first so they run in parallel.
    final dashFuture = _getDashboard(branchId: branchId);
    final salesFuture = _getSales(branchId: branchId, range: state.range);
    final dash = await dashFuture;
    final sales = await salesFuture;
    if (isClosed) return;

    String? dashErr;
    DashboardSummary? summary;
    dash.fold((f) => dashErr = f.message, (v) => summary = v);

    var next = state.copyWith(refreshing: false, clearSalesError: true);
    sales.fold(
      (f) => next = next.copyWith(salesError: f.message),
      (v) => next = next.copyWith(sales: v),
    );

    if (summary != null) {
      emit(next.copyWith(status: DashboardStatus.success, summary: summary));
    } else if (hasData) {
      emit(next.copyWith(status: DashboardStatus.success, error: dashErr));
    } else {
      emit(next.copyWith(status: DashboardStatus.error, error: dashErr));
    }
  }

  Future<void> setRange(DateRange range) async {
    if (range == state.range) return;
    emit(
      state.copyWith(range: range, salesLoading: true, clearSalesError: true),
    );
    final r = await _getSales(branchId: branchId, range: range);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(salesLoading: false, salesError: f.message)),
      (v) => emit(state.copyWith(salesLoading: false, sales: v)),
    );
  }
}
