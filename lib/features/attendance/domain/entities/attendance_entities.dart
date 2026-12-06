import 'package:equatable/equatable.dart';

class Shift extends Equatable {
  const Shift({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.breakMinutes,
    required this.scheduledMinutes,
    this.startsAt,
    this.endsAt,
    this.note,
  });

  final String id;

  /// Branch-local date `YYYY-MM-DD`.
  final String date;

  /// Branch-local `HH:mm:ss`.
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final int scheduledMinutes;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? note;

  @override
  List<Object?> get props => [
    id,
    date,
    startTime,
    endTime,
    breakMinutes,
    scheduledMinutes,
    startsAt,
    endsAt,
    note,
  ];
}

class AttendanceRecord extends Equatable {
  const AttendanceRecord({
    required this.id,
    required this.clockIn,
    required this.workedMinutes,
    required this.lateMinutes,
    required this.leftEarlyMinutes,
    required this.isOpen,
    required this.source,
    this.clockOut,
    this.note,
  });

  final String id;
  final DateTime clockIn;
  final DateTime? clockOut;
  final int workedMinutes;
  final int lateMinutes;
  final int leftEarlyMinutes;
  final bool isOpen;
  final String source;
  final String? note;

  @override
  List<Object?> get props => [
    id,
    clockIn,
    clockOut,
    workedMinutes,
    lateMinutes,
    leftEarlyMinutes,
    isOpen,
    source,
    note,
  ];
}

/// Result of `GET /api/attendance/current/`.
class CurrentAttendance extends Equatable {
  const CurrentAttendance({required this.onDuty, this.attendance, this.shift});

  final bool onDuty;
  final AttendanceRecord? attendance;
  final Shift? shift;

  @override
  List<Object?> get props => [onDuty, attendance, shift];
}
