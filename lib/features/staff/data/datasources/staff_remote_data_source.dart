import 'package:dio/dio.dart';

import '../../../../core/network/paginated.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/shift.dart';
import '../../domain/entities/staff_member.dart';
import '../models/staff_models.dart';

class StaffRemoteDataSource {
  const StaffRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paginated<StaffMember>> getStaff({
    int page = 1,
    String? search,
    String? role,
    String? branchId,
  }) => getPage(
    _dio,
    '/api/staff/',
    page: page,
    query: {
      if (search != null && search.isNotEmpty) 'search': search,
      'role': ?role,
      'branch_id': ?branchId,
      'ordering': 'full_name',
    },
    fromJson: StaffModel.fromJson,
  );

  Future<List<StaffMember>> getAllStaff({String? branchId}) => getAll(
    _dio,
    '/api/staff/',
    query: {
      'branch_id': ?branchId,
      'status': 'active',
      'ordering': 'full_name',
    },
    fromJson: StaffModel.fromJson,
  );

  Future<StaffMember> saveStaff(StaffInput i) async {
    final body = StaffModel.toJson(i);
    final res = i.id == null
        ? await _dio.post<dynamic>('/api/staff/', data: body)
        : await _dio.patch<dynamic>('/api/staff/${i.id}/', data: body);
    return StaffModel.fromJson(unwrapObject(res));
  }

  Future<void> deleteStaff(String id) =>
      _dio.delete<dynamic>('/api/staff/$id/');

  Future<String> resendLogin(String id) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/staff/$id/resend-login-details/',
    );
    return (res.data?['message'] ?? 'Login details sent') as String;
  }
}

class ShiftRemoteDataSource {
  const ShiftRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paginated<Shift>> getShifts({
    int page = 1,
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  }) => getPage(
    _dio,
    '/api/shifts/',
    page: page,
    pageSize: 100,
    query: {
      'date_from': dateFrom,
      'date_to': dateTo,
      'branch_id': ?branchId,
      'staff_id': ?staffId,
      'ordering': 'date',
    },
    fromJson: ShiftModel.fromJson,
  );

  Future<Shift> saveShift(ShiftInput i) async {
    final body = ShiftModel.toJson(i);
    final res = i.id == null
        ? await _dio.post<dynamic>('/api/shifts/', data: body)
        : await _dio.patch<dynamic>('/api/shifts/${i.id}/', data: body);
    return ShiftModel.fromJson(unwrapObject(res));
  }

  Future<int> createBulk(BulkShiftInput i) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/shifts/bulk/',
      data: ShiftModel.bulkToJson(i),
    );
    return ((res.data?['data'] as List?) ?? const []).length;
  }

  Future<void> deleteShift(String id) =>
      _dio.delete<dynamic>('/api/shifts/$id/');
}

class AttendanceRemoteDataSource {
  const AttendanceRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paginated<AttendanceRecord>> getAttendance({
    int page = 1,
    String? dateFrom,
    String? dateTo,
    String? branchId,
    String? staffId,
    bool openOnly = false,
  }) => getPage(
    _dio,
    '/api/attendance/',
    page: page,
    query: {
      // The API needs both dates together.
      if (dateFrom != null && dateTo != null) ...{
        'date_from': dateFrom,
        'date_to': dateTo,
      },
      'branch_id': ?branchId,
      'staff_id': ?staffId,
      if (openOnly) 'open': 'true',
      'ordering': '-clock_in',
    },
    fromJson: AttendanceModel.fromJson,
  );

  Future<AttendanceRecord> saveAttendance(AttendanceInput i) async {
    final create = i.id == null;
    final body = AttendanceModel.toJson(i, create: create);
    final res = create
        ? await _dio.post<dynamic>('/api/attendance/', data: body)
        : await _dio.patch<dynamic>('/api/attendance/${i.id}/', data: body);
    return AttendanceModel.fromJson(unwrapObject(res));
  }

  Future<void> deleteAttendance(String id) =>
      _dio.delete<dynamic>('/api/attendance/$id/');

  Future<List<AttendanceSummaryRow>> getSummary({
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/attendance/summary/',
      queryParameters: {
        'date_from': dateFrom,
        'date_to': dateTo,
        'branch_id': ?branchId,
        'staff_id': ?staffId,
      },
    );
    final data = res.data?['data'] as Map<String, dynamic>? ?? const {};
    return ((data['staff'] as List?) ?? const [])
        .cast<JsonMap>()
        .map(AttendanceModel.summaryFromJson)
        .toList();
  }
}
