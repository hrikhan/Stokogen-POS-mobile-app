import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/shift.dart';
import '../../domain/entities/staff_member.dart';
import '../../domain/repositories/staff_repository.dart';
import '../datasources/staff_remote_data_source.dart';

Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
  try {
    return Right(await run());
  } on DioException catch (e) {
    return Left(mapDioError(e));
  }
}

class StaffRepositoryImpl implements StaffRepository {
  const StaffRepositoryImpl(this._ds);
  final StaffRemoteDataSource _ds;

  @override
  Future<Either<Failure, Paginated<StaffMember>>> getStaff({
    int page = 1,
    String? search,
    String? role,
    String? branchId,
  }) => _guard(
    () => _ds.getStaff(
      page: page,
      search: search,
      role: role,
      branchId: branchId,
    ),
  );

  @override
  Future<Either<Failure, List<StaffMember>>> getAllStaff({String? branchId}) =>
      _guard(() => _ds.getAllStaff(branchId: branchId));

  @override
  Future<Either<Failure, StaffMember>> saveStaff(StaffInput input) =>
      _guard(() => _ds.saveStaff(input));

  @override
  Future<Either<Failure, Unit>> deleteStaff(String id) => _guard(() async {
    await _ds.deleteStaff(id);
    return unit;
  });

  @override
  Future<Either<Failure, String>> resendLogin(String id) =>
      _guard(() => _ds.resendLogin(id));
}

class ShiftRepositoryImpl implements ShiftRepository {
  const ShiftRepositoryImpl(this._ds);
  final ShiftRemoteDataSource _ds;

  @override
  Future<Either<Failure, Paginated<Shift>>> getShifts({
    int page = 1,
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  }) => _guard(
    () => _ds.getShifts(
      page: page,
      dateFrom: dateFrom,
      dateTo: dateTo,
      branchId: branchId,
      staffId: staffId,
    ),
  );

  @override
  Future<Either<Failure, Shift>> saveShift(ShiftInput input) =>
      _guard(() => _ds.saveShift(input));

  @override
  Future<Either<Failure, int>> createBulk(BulkShiftInput input) async {
    try {
      return Right(await _ds.createBulk(input));
    } on DioException catch (e) {
      final msg = _bulkMessage(e.response?.data);
      return Left(msg != null ? ValidationFailure(msg) : mapDioError(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteShift(String id) => _guard(() async {
    await _ds.deleteShift(id);
    return unit;
  });
}

class AttendanceRepositoryImpl implements AttendanceRepository {
  const AttendanceRepositoryImpl(this._ds);
  final AttendanceRemoteDataSource _ds;

  @override
  Future<Either<Failure, Paginated<AttendanceRecord>>> getAttendance({
    int page = 1,
    String? dateFrom,
    String? dateTo,
    String? branchId,
    String? staffId,
    bool openOnly = false,
  }) => _guard(
    () => _ds.getAttendance(
      page: page,
      dateFrom: dateFrom,
      dateTo: dateTo,
      branchId: branchId,
      staffId: staffId,
      openOnly: openOnly,
    ),
  );

  @override
  Future<Either<Failure, AttendanceRecord>> saveAttendance(
    AttendanceInput input,
  ) => _guard(() => _ds.saveAttendance(input));

  @override
  Future<Either<Failure, Unit>> deleteAttendance(String id) => _guard(() async {
    await _ds.deleteAttendance(id);
    return unit;
  });

  @override
  Future<Either<Failure, List<AttendanceSummaryRow>>> getSummary({
    required String dateFrom,
    required String dateTo,
    String? branchId,
    String? staffId,
  }) => _guard(
    () => _ds.getSummary(
      dateFrom: dateFrom,
      dateTo: dateTo,
      branchId: branchId,
      staffId: staffId,
    ),
  );
}

/// `{"shifts": [{"staff_id", "date", "errors": {field: [msg]}}]}` -> readable text.
String? _bulkMessage(Object? data) {
  if (data is! Map || data['shifts'] is! List) return null;
  final lines = <String>[];
  for (final item in (data['shifts'] as List).whereType<Map>()) {
    final errors = item['errors'];
    String? first;
    if (errors is Map) {
      for (final v in errors.values) {
        if (v is List && v.isNotEmpty) {
          first = '${v.first}';
          break;
        }
        if (v is String) {
          first = v;
          break;
        }
      }
    }
    lines.add('${item['date'] ?? ''}: ${first ?? 'invalid'}');
  }
  if (lines.isEmpty) return null;
  final shown = lines.take(3).join('\n');
  return lines.length > 3 ? '$shown\n…and ${lines.length - 3} more' : shown;
}
