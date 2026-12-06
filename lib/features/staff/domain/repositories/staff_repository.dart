import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/attendance.dart';
import '../entities/shift.dart';
import '../entities/staff_member.dart';

abstract interface class StaffRepository {
  Future<Either<Failure, Paginated<StaffMember>>> getStaff({
    int page = 1,
    String? search,
    String? role,
    String? branchId,
  });

  /// Every staff member of a branch (pickers).
  Future<Either<Failure, List<StaffMember>>> getAllStaff({String? branchId});

  Future<Either<Failure, StaffMember>> saveStaff(StaffInput input);
  Future<Either<Failure, Unit>> deleteStaff(String id);
  Future<Either<Failure, String>> resendLogin(String id);
}

abstract interface class ShiftRepository {
  Future<Either<Failure, Paginated<Shift>>> getShifts({
    int page = 1,
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  });
  Future<Either<Failure, Shift>> saveShift(ShiftInput input);
  Future<Either<Failure, int>> createBulk(BulkShiftInput input);
  Future<Either<Failure, Unit>> deleteShift(String id);
}

abstract interface class AttendanceRepository {
  Future<Either<Failure, Paginated<AttendanceRecord>>> getAttendance({
    int page = 1,
    String? dateFrom,
    String? dateTo,
    String? branchId,
    String? staffId,
    bool openOnly = false,
  });
  Future<Either<Failure, AttendanceRecord>> saveAttendance(
    AttendanceInput input,
  );
  Future<Either<Failure, Unit>> deleteAttendance(String id);
  Future<Either<Failure, List<AttendanceSummaryRow>>> getSummary({
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  });
}
