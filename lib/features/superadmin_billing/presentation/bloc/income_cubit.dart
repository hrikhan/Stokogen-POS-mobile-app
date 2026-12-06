import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/revenue.dart';
import '../../domain/usecases/billing_usecases.dart';
import '../format.dart';
import 'notice.dart';

enum RangePreset {
  thisMonth('This month'),
  last30('Last 30 days'),
  last90('Last 90 days'),
  thisYear('This year'),
  custom('Custom');

  const RangePreset(this.label);
  final String label;
}

enum IncomeStatus { loading, success, error }

class IncomeState extends Equatable {
  const IncomeState({
    this.status = IncomeStatus.loading,
    this.summary,
    this.preset = RangePreset.thisMonth,
    this.customFrom,
    this.customTo,
    this.error,
    this.refreshing = false,
    this.exporting = false,
    this.exported,
    this.notice,
  });

  final IncomeStatus status;
  final RevenueSummary? summary;
  final RangePreset preset;
  final DateTime? customFrom;
  final DateTime? customTo;
  final String? error;
  final bool refreshing;
  final bool exporting;
  final File? exported;
  final Notice? notice;

  IncomeState copyWith({
    IncomeStatus? status,
    RevenueSummary? summary,
    RangePreset? preset,
    DateTime? customFrom,
    DateTime? customTo,
    String? error,
    bool? refreshing,
    bool? exporting,
    File? exported,
    Notice? notice,
  }) => IncomeState(
    status: status ?? this.status,
    summary: summary ?? this.summary,
    preset: preset ?? this.preset,
    customFrom: customFrom ?? this.customFrom,
    customTo: customTo ?? this.customTo,
    error: error,
    refreshing: refreshing ?? this.refreshing,
    exporting: exporting ?? this.exporting,
    exported: exported,
    notice: notice ?? this.notice,
  );

  @override
  List<Object?> get props => [
    status,
    summary,
    preset,
    customFrom,
    customTo,
    error,
    refreshing,
    exporting,
    exported,
    notice,
  ];
}

class IncomeCubit extends Cubit<IncomeState> {
  IncomeCubit(this._revenue, this._export) : super(const IncomeState());
  final GetRevenue _revenue;
  final ExportPaymentsCsv _export;
  int _n = 0;

  /// (from, to) as yyyy-MM-dd, or null for the API default (this month).
  (String, String)? _range(IncomeState s) {
    final now = toPlatformTime(DateTime.now().toUtc());
    final today = DateTime(now.year, now.month, now.day);
    switch (s.preset) {
      case RangePreset.thisMonth:
        return null;
      case RangePreset.last30:
        return (
          apiDate(today.subtract(const Duration(days: 29))),
          apiDate(today),
        );
      case RangePreset.last90:
        return (
          apiDate(today.subtract(const Duration(days: 89))),
          apiDate(today),
        );
      case RangePreset.thisYear:
        return (apiDate(DateTime(today.year)), apiDate(today));
      case RangePreset.custom:
        if (s.customFrom == null || s.customTo == null) return null;
        return (apiDate(s.customFrom!), apiDate(s.customTo!));
    }
  }

  Future<void> load({bool silent = false}) async {
    emit(
      silent
          ? state.copyWith(refreshing: true)
          : state.copyWith(status: IncomeStatus.loading),
    );
    final r = _range(state);
    final res = await _revenue(dateFrom: r?.$1, dateTo: r?.$2);
    res.fold(
      (f) => emit(
        silent && state.summary != null
            ? state.copyWith(
                refreshing: false,
                notice: Notice(++_n, f.message, error: true),
              )
            : state.copyWith(
                status: IncomeStatus.error,
                error: f.message,
                refreshing: false,
              ),
      ),
      (s) => emit(
        state.copyWith(
          status: IncomeStatus.success,
          summary: s,
          refreshing: false,
        ),
      ),
    );
  }

  Future<void> setPreset(RangePreset p) {
    emit(state.copyWith(preset: p));
    return load();
  }

  Future<void> setCustom(DateTime from, DateTime to) {
    emit(
      state.copyWith(
        preset: RangePreset.custom,
        customFrom: from,
        customTo: to,
      ),
    );
    return load();
  }

  Future<void> exportCsv() async {
    final s = state.summary;
    if (s == null || state.exporting) return;
    emit(state.copyWith(exporting: true));
    final r = await _export(dateFrom: s.dateFrom, dateTo: s.dateTo);
    r.fold(
      (f) => emit(
        state.copyWith(
          exporting: false,
          notice: Notice(++_n, f.message, error: true),
        ),
      ),
      (file) => emit(state.copyWith(exporting: false, exported: file)),
    );
  }
}
