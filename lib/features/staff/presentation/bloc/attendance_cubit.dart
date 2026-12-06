import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/usecases/staff_usecases.dart';
import 'paged_cubit.dart';

final _ymd = DateFormat('yyyy-MM-dd');

/// Attendance records for a local date range; optional "on duty now" filter.
class AttendanceCubit extends PagedCubit<AttendanceRecord> {
  AttendanceCubit({
    required GetAttendanceUseCase getAttendance,
    required DeleteAttendanceUseCase deleteAttendance,
    required this.branchId,
    this.staffId,
    DateTime? today,
  }) : _get = getAttendance,
       _delete = deleteAttendance {
    final t = today ?? DateTime.now();
    _to = DateTime(t.year, t.month, t.day);
    _from = _to.subtract(const Duration(days: 6));
  }

  final GetAttendanceUseCase _get;
  final DeleteAttendanceUseCase _delete;
  final String? branchId;
  final String? staffId;
  late DateTime _from;
  late DateTime _to;
  bool _openOnly = false;

  DateTime get from => _from;
  DateTime get to => _to;
  bool get openOnly => _openOnly;

  @override
  Future<Either<Failure, Paginated<AttendanceRecord>>> fetch(int page) => _get(
    page: page,
    dateFrom: _openOnly ? null : _ymd.format(_from),
    dateTo: _openOnly ? null : _ymd.format(_to),
    branchId: branchId,
    staffId: staffId,
    openOnly: _openOnly,
  );

  void setRange(DateTime from, DateTime to) {
    _from = from;
    _to = to;
    load();
  }

  void setOpenOnly(bool v) {
    if (_openOnly == v) return;
    _openOnly = v;
    load();
  }

  Future<String?> delete(String id) async {
    final r = await _delete(id);
    return r.fold((f) => f.message, (_) {
      refresh();
      return null;
    });
  }
}

class SummaryState extends Equatable {
  const SummaryState({this.loading = true, this.rows = const [], this.error});
  final bool loading;
  final List<AttendanceSummaryRow> rows;
  final String? error;

  @override
  List<Object?> get props => [loading, rows, error];
}

/// Per-staff attendance summary (max 93 days).
class AttendanceSummaryCubit extends Cubit<SummaryState> {
  AttendanceSummaryCubit(this._get, this.branchId, {DateTime? today})
    : super(const SummaryState()) {
    final t = today ?? DateTime.now();
    _to = DateTime(t.year, t.month, t.day);
    _from = _to.subtract(const Duration(days: 6));
  }

  final GetAttendanceSummaryUseCase _get;
  final String? branchId;
  late DateTime _from;
  late DateTime _to;

  DateTime get from => _from;
  DateTime get to => _to;

  static const maxDays = 93;

  Future<void> load() async {
    emit(const SummaryState());
    final r = await _get(
      dateFrom: _ymd.format(_from),
      dateTo: _ymd.format(_to),
      branchId: branchId,
    );
    if (isClosed) return;
    r.fold(
      (f) => emit(SummaryState(loading: false, error: f.message)),
      (rows) => emit(SummaryState(loading: false, rows: rows)),
    );
  }

  void setRange(DateTime from, DateTime to) {
    if (to.difference(from).inDays + 1 > maxDays) {
      emit(
        SummaryState(loading: false, error: 'Choose at most $maxDays days.'),
      );
      return;
    }
    _from = from;
    _to = to;
    load();
  }
}
