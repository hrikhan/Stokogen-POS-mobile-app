import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import 'reservation_entities.dart';
import 'reservation_repository.dart';

class GetReservationsForDate {
  const GetReservationsForDate(this._r);
  final ReservationRepository _r;
  Future<Either<Failure, List<Reservation>>> call(
    String branchId,
    String date,
  ) => _r.getForDate(branchId, date);
}

class SaveReservation {
  const SaveReservation(this._r);
  final ReservationRepository _r;
  Future<Either<Failure, Reservation>> call(
    String branchId,
    ReservationDraft draft, {
    String? id,
  }) =>
      id == null ? _r.create(branchId, draft) : _r.update(id, branchId, draft);
}

class SetReservationStatus {
  const SetReservationStatus(this._r);
  final ReservationRepository _r;
  Future<Either<Failure, Reservation>> call(
    String id,
    ReservationStatus status,
  ) => _r.setStatus(id, status);
}

class MarkReservationNoShow {
  const MarkReservationNoShow(this._r);
  final ReservationRepository _r;
  Future<Either<Failure, Reservation>> call(String id) => _r.markNoShow(id);
}

class DeleteReservation {
  const DeleteReservation(this._r);
  final ReservationRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.delete(id);
}

class CheckAvailability {
  const CheckAvailability(this._r);
  final ReservationRepository _r;
  Future<Either<Failure, Availability>> call({
    required String branchId,
    required String date,
    required String time,
    required int durationMinutes,
    required int guests,
  }) => _r.availability(
    branchId: branchId,
    date: date,
    time: time,
    durationMinutes: durationMinutes,
    guests: guests,
  );
}
