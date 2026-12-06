import '../../../../core/network/paginated.dart';
import '../../../auth/domain/entities/user.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/shift.dart';
import '../../domain/entities/staff_member.dart';

int _int(Object? v) => (v as num?)?.toInt() ?? 0;

class StaffModel {
  const StaffModel._();

  static StaffMember fromJson(JsonMap j) => StaffMember(
    id: j['id'] as String,
    userId: j['user_id'] as String?,
    fullName: (j['full_name'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    phone: j['phone'] as String?,
    branchId: j['branch_id'] as String?,
    joinDate: j['join_date'] as String?,
    role: UserRole.fromApi(j['role'] as String?),
    active: (j['status'] ?? 'active') == 'active',
  );

  static String roleToApi(UserRole r) => switch (r) {
    UserRole.superAdmin => 'SUPER_ADMIN',
    UserRole.businessAdmin => 'BUSINESS_ADMIN',
    UserRole.manager => 'MANAGER',
    UserRole.cashier => 'CASHIER',
    UserRole.waiter => 'WAITER',
    UserRole.kitchen => 'KITCHEN',
    UserRole.inventoryManager => 'INVENTORY_MANAGER',
    UserRole.warehouseIncharge => 'WAREHOUSE_INCHARGE',
  };

  static JsonMap toJson(StaffInput i) => {
    'full_name': i.fullName.trim(),
    'email': i.email.trim(),
    'role': roleToApi(i.role),
    'status': i.active ? 'active' : 'inactive',
    'join_date': i.joinDate,
    if (i.phone != null && i.phone!.trim().isNotEmpty) 'phone': i.phone!.trim(),
    'branch_id': ?i.branchId,
  };
}

class ShiftModel {
  const ShiftModel._();

  static String _hm(Object? v) {
    final s = '${v ?? ''}';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  static Shift fromJson(JsonMap j) {
    final staff =
        (j['staff'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    return Shift(
      id: j['id'] as String,
      staffId: (staff['id'] ?? j['staff_id'] ?? '') as String,
      staffName: (staff['full_name'] ?? '') as String,
      staffRole: staff['role'] as String?,
      branchId: j['branch_id'] as String?,
      date: (j['date'] ?? '') as String,
      startTime: _hm(j['start_time']),
      endTime: _hm(j['end_time']),
      breakMinutes: _int(j['break_minutes']),
      scheduledMinutes: _int(j['scheduled_minutes']),
      note: j['note'] as String?,
    );
  }

  static JsonMap toJson(ShiftInput i) => {
    'staff_id': i.staffId,
    'date': i.date,
    'start_time': i.startTime,
    'end_time': i.endTime,
    'break_minutes': i.breakMinutes,
    'note': i.note ?? '',
    'branch_id': ?i.branchId,
  };

  static JsonMap bulkToJson(BulkShiftInput i) => {
    'staff_ids': i.staffIds,
    'dates': i.dates,
    'start_time': i.startTime,
    'end_time': i.endTime,
    'break_minutes': i.breakMinutes,
    'branch_id': ?i.branchId,
  };
}

class AttendanceModel {
  const AttendanceModel._();

  static AttendanceRecord fromJson(JsonMap j) {
    final staff =
        (j['staff'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    final out = j['clock_out'] as String?;
    return AttendanceRecord(
      id: j['id'] as String,
      staffId: (staff['id'] ?? j['staff_id'] ?? '') as String,
      staffName: (staff['full_name'] ?? '') as String,
      staffRole: staff['role'] as String?,
      branchId: j['branch_id'] as String?,
      shiftId: j['shift_id'] as String?,
      clockIn: DateTime.parse(j['clock_in'] as String).toUtc(),
      clockOut: out == null ? null : DateTime.parse(out).toUtc(),
      source: (j['source'] ?? 'SELF') as String,
      note: j['note'] as String?,
      workedMinutes: _int(j['worked_minutes']),
      lateMinutes: _int(j['late_minutes']),
      leftEarlyMinutes: _int(j['left_early_minutes']),
      isOpen: j['is_open'] == true || out == null,
    );
  }

  static JsonMap toJson(AttendanceInput i, {required bool create}) => {
    if (create) 'staff_id': i.staffId,
    'clock_in': i.clockIn.toUtc().toIso8601String(),
    // null clears nothing on create; on update sends explicit null only if absent.
    if (i.clockOut != null) 'clock_out': i.clockOut!.toUtc().toIso8601String(),
    'note': i.note.trim(),
    if (create) 'branch_id': ?i.branchId,
  };

  static AttendanceSummaryRow summaryFromJson(JsonMap j) {
    final staff =
        (j['staff'] as Map?)?.cast<String, dynamic>() ??
        const <String, dynamic>{};
    return AttendanceSummaryRow(
      staffId: (staff['id'] ?? '') as String,
      staffName: (staff['full_name'] ?? '') as String,
      staffRole: staff['role'] as String?,
      scheduledShifts: _int(j['scheduled_shifts']),
      scheduledMinutes: _int(j['scheduled_minutes']),
      attendedShifts: _int(j['attended_shifts']),
      absentShifts: _int(j['absent_shifts']),
      lateCount: _int(j['late_count']),
      lateMinutes: _int(j['late_minutes']),
      leftEarlyCount: _int(j['left_early_count']),
      attendanceRecords: _int(j['attendance_records']),
      workedMinutes: _int(j['worked_minutes']),
      onDuty: j['on_duty'] == true,
    );
  }
}
