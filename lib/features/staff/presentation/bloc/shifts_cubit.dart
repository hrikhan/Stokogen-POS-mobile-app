import 'package:dartz/dartz.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/shift.dart';
import '../../domain/usecases/staff_usecases.dart';
import 'paged_cubit.dart';

/// Shifts of one week (Mon-Sun), optionally for one staff member.
class ShiftsCubit extends PagedCubit<Shift> {
  ShiftsCubit({
    required GetShiftsUseCase getShifts,
    required DeleteShiftUseCase deleteShift,
    required this.branchId,
    this.staffId,
    DateTime? today,
  }) : _get = getShifts,
       _delete = deleteShift,
       _weekStart = mondayOf(today ?? DateTime.now());

  final GetShiftsUseCase _get;
  final DeleteShiftUseCase _delete;
  final String? branchId;
  final String? staffId;
  DateTime _weekStart;

  static final _fmt = DateFormat('yyyy-MM-dd');

  static DateTime mondayOf(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  DateTime get weekStart => _weekStart;
  DateTime get weekEnd => _weekStart.add(const Duration(days: 6));

  @override
  Future<Either<Failure, Paginated<Shift>>> fetch(int page) => _get(
    page: page,
    dateFrom: _fmt.format(_weekStart),
    dateTo: _fmt.format(weekEnd),
    branchId: branchId,
    staffId: staffId,
  );

  void shiftWeek(int weeks) {
    _weekStart = _weekStart.add(Duration(days: 7 * weeks));
    load();
  }

  void goToday() {
    _weekStart = mondayOf(DateTime.now());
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
