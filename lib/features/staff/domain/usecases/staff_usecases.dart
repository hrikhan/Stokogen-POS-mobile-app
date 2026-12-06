import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/attendance.dart';
import '../entities/shift.dart';
import '../entities/staff_member.dart';
import '../repositories/staff_repository.dart';

// ---- staff
class GetStaffPageUseCase {
  const GetStaffPageUseCase(this._r);
  final StaffRepository _r;
  Future<Either<Failure, Paginated<StaffMember>>> call({
    int page = 1,
    String? search,
    String? role,
    String? branchId,
  }) => _r.getStaff(page: page, search: search, role: role, branchId: branchId);
}

class GetAllStaffUseCase {
  const GetAllStaffUseCase(this._r);
  final StaffRepository _r;
  Future<Either<Failure, List<StaffMember>>> call({String? branchId}) =>
      _r.getAllStaff(branchId: branchId);
}

class SaveStaffUseCase {
  const SaveStaffUseCase(this._r);
  final StaffRepository _r;
  Future<Either<Failure, StaffMember>> call(StaffInput input) =>
      _r.saveStaff(input);
}

class DeleteStaffUseCase {
  const DeleteStaffUseCase(this._r);
  final StaffRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.deleteStaff(id);
}

class ResendStaffLoginUseCase {
  const ResendStaffLoginUseCase(this._r);
  final StaffRepository _r;
  Future<Either<Failure, String>> call(String id) => _r.resendLogin(id);
}

// ---- shifts
class GetShiftsUseCase {
  const GetShiftsUseCase(this._r);
  final ShiftRepository _r;
  Future<Either<Failure, Paginated<Shift>>> call({
    int page = 1,
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  }) => _r.getShifts(
    page: page,
    dateFrom: dateFrom,
    dateTo: dateTo,
    branchId: branchId,
    staffId: staffId,
  );
}

class SaveShiftUseCase {
  const SaveShiftUseCase(this._r);
  final ShiftRepository _r;
  Future<Either<Failure, Shift>> call(ShiftInput input) => _r.saveShift(input);
}

class CreateBulkShiftsUseCase {
  const CreateBulkShiftsUseCase(this._r);
  final ShiftRepository _r;
  Future<Either<Failure, int>> call(BulkShiftInput input) =>
      _r.createBulk(input);
}

class DeleteShiftUseCase {
  const DeleteShiftUseCase(this._r);
  final ShiftRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.deleteShift(id);
}

// ---- attendance
class GetAttendanceUseCase {
  const GetAttendanceUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, Paginated<AttendanceRecord>>> call({
    int page = 1,
    String? dateFrom,
    String? dateTo,
    String? branchId,
    String? staffId,
    bool openOnly = false,
  }) => _r.getAttendance(
    page: page,
    dateFrom: dateFrom,
    dateTo: dateTo,
    branchId: branchId,
    staffId: staffId,
    openOnly: openOnly,
  );
}

class SaveAttendanceUseCase {
  const SaveAttendanceUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, AttendanceRecord>> call(AttendanceInput input) =>
      _r.saveAttendance(input);
}

class DeleteAttendanceUseCase {
  const DeleteAttendanceUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.deleteAttendance(id);
}

class GetAttendanceSummaryUseCase {
  const GetAttendanceSummaryUseCase(this._r);
  final AttendanceRepository _r;
  Future<Either<Failure, List<AttendanceSummaryRow>>> call({
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  }) => _r.getSummary(
    dateFrom: dateFrom,
    dateTo: dateTo,
    branchId: branchId,
    staffId: staffId,
  );
}
