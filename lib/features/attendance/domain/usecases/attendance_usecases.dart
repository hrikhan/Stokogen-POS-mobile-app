import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/attendance_entities.dart';
import '../repositories/attendance_repository.dart';

class GetCurrentAttendanceUseCase {
  const GetCurrentAttendanceUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, CurrentAttendance>> call() => _r.getCurrent();
}

class ClockInUseCase {
  const ClockInUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, AttendanceRecord>> call({String? note}) =>
      _r.clockIn(note: note);
}

class ClockOutUseCase {
  const ClockOutUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, AttendanceRecord>> call({String? note}) =>
      _r.clockOut(note: note);
}

class GetAttendanceHistoryUseCase {
  const GetAttendanceHistoryUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, Paginated<AttendanceRecord>>> call({int page = 1}) =>
      _r.getHistory(page: page);
}

class GetMyShiftsUseCase {
  const GetMyShiftsUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, Paginated<Shift>>> call({
    required String dateFrom,
    required String dateTo,
    int page = 1,
  }) => _r.getMyShifts(dateFrom: dateFrom, dateTo: dateTo, page: page);
}
