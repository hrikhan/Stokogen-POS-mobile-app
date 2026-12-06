import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/attendance_entities.dart';

abstract interface class AttendanceRepository {
  Future<Either<Failure, CurrentAttendance>> getCurrent();
  Future<Either<Failure, AttendanceRecord>> clockIn({String? note});
  Future<Either<Failure, AttendanceRecord>> clockOut({String? note});
  Future<Either<Failure, Paginated<AttendanceRecord>>> getHistory({
    int page = 1,
  });

  /// My shifts between two branch-local dates (`YYYY-MM-DD`).
  Future<Either<Failure, Paginated<Shift>>> getMyShifts({
    required String dateFrom,
    required String dateTo,
    int page = 1,
  });
}
