import 'package:dio/dio.dart';

import '../../../../core/network/paginated.dart';
import '../../domain/entities/attendance_entities.dart';
import '../models/attendance_models.dart';

class AttendanceRemoteDataSource {
  const AttendanceRemoteDataSource(this._dio);
  final Dio _dio;

  Future<CurrentAttendance> current() async {
    final res = await _dio.get<dynamic>('/api/attendance/current/');
    return AttendanceMapper.current(unwrapObject(res));
  }

  Future<AttendanceRecord> clockIn(String? note) async {
    final res = await _dio.post<dynamic>(
      '/api/attendance/clock-in/',
      data: _body(note),
    );
    return AttendanceMapper.record(unwrapObject(res));
  }

  Future<AttendanceRecord> clockOut(String? note) async {
    final res = await _dio.post<dynamic>(
      '/api/attendance/clock-out/',
      data: _body(note),
    );
    return AttendanceMapper.record(unwrapObject(res));
  }

  Future<Paginated<AttendanceRecord>> history(int page) => getPage(
    _dio,
    '/api/attendance/',
    page: page,
    query: {'mine': true, 'ordering': '-clock_in'},
    fromJson: AttendanceMapper.record,
  );

  Future<Paginated<Shift>> shifts(String from, String to, int page) => getPage(
    _dio,
    '/api/shifts/',
    page: page,
    query: {'mine': true, 'date_from': from, 'date_to': to, 'ordering': 'date'},
    fromJson: AttendanceMapper.shift,
  );

  Map<String, dynamic> _body(String? note) => {
    if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
  };
}
