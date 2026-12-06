import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/attendance_entities.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_remote_data_source.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  const AttendanceRepositoryImpl(this._remote);
  final AttendanceRemoteDataSource _remote;

  Future<Either<Failure, T>> _run<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on DioException catch (e) {
      return Left(mapDioError(e));
    }
  }

  @override
  Future<Either<Failure, CurrentAttendance>> getCurrent() =>
      _run(_remote.current);

  @override
  Future<Either<Failure, AttendanceRecord>> clockIn({String? note}) =>
      _run(() => _remote.clockIn(note));

  @override
  Future<Either<Failure, AttendanceRecord>> clockOut({String? note}) =>
      _run(() => _remote.clockOut(note));

  @override
  Future<Either<Failure, Paginated<AttendanceRecord>>> getHistory({
    int page = 1,
  }) => _run(() => _remote.history(page));

  @override
  Future<Either<Failure, Paginated<Shift>>> getMyShifts({
    required String dateFrom,
    required String dateTo,
    int page = 1,
  }) => _run(() => _remote.shifts(dateFrom, dateTo, page));
}
