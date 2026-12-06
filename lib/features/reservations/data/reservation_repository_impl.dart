import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/guard.dart';
import '../../../core/network/paginated.dart';
import '../domain/reservation_entities.dart';
import '../domain/reservation_repository.dart';
import 'reservation_models.dart';

class ReservationRepositoryImpl implements ReservationRepository {
  ReservationRepositoryImpl(this._dio);
  final Dio _dio;

  @override
  Future<Either<Failure, List<Reservation>>> getForDate(
    String branchId,
    String date,
  ) => guardCall(() async {
    final list = await getAll(
      _dio,
      '/api/reservations/',
      query: {'branch_id': branchId, 'reservation_date': date},
      fromJson: ReservationModel.fromJson,
    );
    list.sort((a, b) => a.time.compareTo(b.time));
    return list;
  });

  @override
  Future<Either<Failure, Reservation>> create(
    String branchId,
    ReservationDraft draft,
  ) => guardCall(() async {
    final res = await _dio.post<dynamic>(
      '/api/reservations/',
      data: ReservationModel.toJson(branchId, draft),
    );
    return ReservationModel.fromJson(unwrapObject(res));
  });

  @override
  Future<Either<Failure, Reservation>> update(
    String id,
    String branchId,
    ReservationDraft draft,
  ) => guardCall(() async {
    final res = await _dio.put<dynamic>(
      '/api/reservations/$id/',
      data: ReservationModel.toJson(branchId, draft),
    );
    return ReservationModel.fromJson(unwrapObject(res));
  });

  @override
  Future<Either<Failure, Reservation>> setStatus(
    String id,
    ReservationStatus status,
  ) => guardCall(() async {
    final res = await _dio.patch<dynamic>(
      '/api/reservations/$id/',
      data: {'status': status.api},
    );
    return ReservationModel.fromJson(unwrapObject(res));
  });

  @override
  Future<Either<Failure, Reservation>> markNoShow(String id) =>
      guardCall(() async {
        final res = await _dio.post<dynamic>('/api/reservations/$id/no-show/');
        return ReservationModel.fromJson(unwrapObject(res));
      });

  @override
  Future<Either<Failure, Unit>> delete(String id) => guardCall(() async {
    await _dio.delete<dynamic>('/api/reservations/$id/');
    return unit;
  });

  @override
  Future<Either<Failure, Availability>> availability({
    required String branchId,
    required String date,
    required String time,
    required int durationMinutes,
    required int guests,
  }) => guardCall(() async {
    final res = await _dio.get<dynamic>(
      '/api/reservations/availability/',
      queryParameters: {
        'branch_id': branchId,
        'date': date,
        'time': time.length > 5 ? time.substring(0, 5) : time,
        'duration_minutes': durationMinutes,
        'guests': guests,
      },
    );
    return ReservationModel.availabilityFromJson(unwrapObject(res));
  });
}
