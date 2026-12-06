import '../../../../core/network/paginated.dart';
import '../../domain/entities/attendance_entities.dart';

class AttendanceMapper {
  const AttendanceMapper._();

  static DateTime? _dt(Object? v) =>
      v == null ? null : DateTime.tryParse('$v')?.toLocal();
  static int _int(Object? v) => (v as num?)?.toInt() ?? 0;

  static Shift shift(JsonMap j) => Shift(
    id: j['id'] as String,
    date: '${j['date'] ?? ''}',
    startTime: '${j['start_time'] ?? ''}',
    endTime: '${j['end_time'] ?? ''}',
    breakMinutes: _int(j['break_minutes']),
    scheduledMinutes: _int(j['scheduled_minutes']),
    startsAt: _dt(j['starts_at']),
    endsAt: _dt(j['ends_at']),
    note: j['note'] as String?,
  );

  static AttendanceRecord record(JsonMap j) => AttendanceRecord(
    id: j['id'] as String,
    clockIn: _dt(j['clock_in']) ?? DateTime.now(),
    clockOut: _dt(j['clock_out']),
    workedMinutes: _int(j['worked_minutes']),
    lateMinutes: _int(j['late_minutes']),
    leftEarlyMinutes: _int(j['left_early_minutes']),
    isOpen: j['is_open'] == true,
    source: '${j['source'] ?? 'SELF'}',
    note: j['note'] as String?,
  );

  static CurrentAttendance current(JsonMap j) => CurrentAttendance(
    onDuty: j['on_duty'] == true,
    attendance: j['attendance'] is Map<String, dynamic>
        ? record(j['attendance'] as JsonMap)
        : null,
    shift: j['shift'] is Map<String, dynamic>
        ? shift(j['shift'] as JsonMap)
        : null,
  );
}
