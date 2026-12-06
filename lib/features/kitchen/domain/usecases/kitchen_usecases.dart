import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/kitchen_entities.dart';
import '../repositories/kitchen_repository.dart';

class GetKitchenTicketsUseCase {
  const GetKitchenTicketsUseCase(this._r);
  final KitchenRepository _r;
  Future<Either<Failure, List<KitchenTicket>>> call(String branchId) =>
      _r.getTickets(branchId);
}

class GetKitchenStatsUseCase {
  const GetKitchenStatsUseCase(this._r);
  final KitchenRepository _r;
  Future<Either<Failure, KitchenStats>> call(String branchId) =>
      _r.getStats(branchId);
}

class TicketActionUseCase {
  const TicketActionUseCase(this._r);
  final KitchenRepository _r;
  Future<Either<Failure, KitchenTicket>> call(
    String id,
    TicketAction a, {
    String? note,
  }) => _r.ticketAction(id, a, note: note);
}

class ItemActionUseCase {
  const ItemActionUseCase(this._r);
  final KitchenRepository _r;
  Future<Either<Failure, void>> call(String id, ItemAction a, {String? note}) =>
      _r.itemAction(id, a, note: note);
}

class SetTicketPriorityUseCase {
  const SetTicketPriorityUseCase(this._r);
  final KitchenRepository _r;
  Future<Either<Failure, KitchenTicket>> call(String id, TicketPriority p) =>
      _r.setPriority(id, p);
}

class AssignTicketStaffUseCase {
  const AssignTicketStaffUseCase(this._r);
  final KitchenRepository _r;
  Future<Either<Failure, KitchenTicket>> call(
    String ticketId,
    String staffId, {
    required bool assign,
  }) => assign
      ? _r.assignStaff(ticketId, staffId)
      : _r.unassignStaff(ticketId, staffId);
}
