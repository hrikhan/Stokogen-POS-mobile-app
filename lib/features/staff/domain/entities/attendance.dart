import 'package:equatable/equatable.dart';

class AttendanceRecord extends Equatable {
  const AttendanceRecord({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.clockIn,
    required this.source,
    required this.workedMinutes,
    required this.lateMinutes,
    required this.leftEarlyMinutes,
    required this.isOpen,
    this.staffRole,
    this.branchId,
    this.shiftId,
    this.clockOut,
    this.note,
  });

  final String id;
  final String staffId;
  final String staffName;
  final String? staffRole;
  final String? branchId;
  final String? shiftId;

  /// UTC instants; show them in the branch time zone.
  final DateTime clockIn;
  final DateTime? clockOut;
  final String source; // SELF | MANUAL
  final String? note;
  final int workedMinutes;
  final int lateMinutes;
  final int leftEarlyMinutes;
  final bool isOpen;

  @override
  List<Object?> get props => [
    id,
    staffId,
    staffName,
    staffRole,
    branchId,
    shiftId,
    clockIn,
    clockOut,
    source,
    note,
    workedMinutes,
    lateMinutes,
    leftEarlyMinutes,
    isOpen,
  ];
}

class AttendanceInput extends Equatable {
  const AttendanceInput({
    this.id,
    required this.staffId,
    required this.clockIn,
    required this.note,
    this.clockOut,
    this.branchId,
  });

  final String? id;
  final String staffId;
  final String? branchId;
  final DateTime clockIn; // UTC
  final DateTime? clockOut; // UTC
  final String note; // required by the API on every manual change

  @override
  List<Object?> get props => [id, staffId, branchId, clockIn, clockOut, note];
}

class AttendanceSummaryRow extends Equatable {
  const AttendanceSummaryRow({
    required this.staffId,
    required this.staffName,
    required this.scheduledShifts,
    required this.scheduledMinutes,
    required this.attendedShifts,
    required this.absentShifts,
    required this.lateCount,
    required this.lateMinutes,
    required this.leftEarlyCount,
    required this.attendanceRecords,
    required this.workedMinutes,
    required this.onDuty,
    this.staffRole,
  });

  final String staffId;
  final String staffName;
  final String? staffRole;
  final int scheduledShifts;
  final int scheduledMinutes;
  final int attendedShifts;
  final int absentShifts;
  final int lateCount;
  final int lateMinutes;
  final int leftEarlyCount;
  final int attendanceRecords;
  final int workedMinutes;
  final bool onDuty;

  @override
  List<Object?> get props => [
    staffId,
    staffName,
    staffRole,
    scheduledShifts,
    scheduledMinutes,
    attendedShifts,
    absentShifts,
    lateCount,
    lateMinutes,
    leftEarlyCount,
    attendanceRecords,
    workedMinutes,
    onDuty,
  ];
}
