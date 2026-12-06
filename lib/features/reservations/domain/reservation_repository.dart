import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import 'reservation_entities.dart';

abstract interface class ReservationRepository {
  /// All reservations of a branch on one local date.
  Future<Either<Failure, List<Reservation>>> getForDate(
    String branchId,
    String date,
  );

  Future<Either<Failure, Reservation>> create(
    String branchId,
    ReservationDraft draft,
  );

  Future<Either<Failure, Reservation>> update(
    String id,
    String branchId,
    ReservationDraft draft,
  );

  Future<Either<Failure, Reservation>> setStatus(
    String id,
    ReservationStatus status,
  );

  Future<Either<Failure, Reservation>> markNoShow(String id);

  Future<Either<Failure, Unit>> delete(String id);

  Future<Either<Failure, Availability>> availability({
    required String branchId,
    required String date,
    required String time,
    required int durationMinutes,
    required int guests,
  });
}
