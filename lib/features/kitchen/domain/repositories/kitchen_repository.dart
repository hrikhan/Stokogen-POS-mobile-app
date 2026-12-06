import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/kitchen_entities.dart';

abstract interface class KitchenRepository {
  /// Most recent tickets (newest first) for a branch.
  Future<Either<Failure, List<KitchenTicket>>> getTickets(String branchId);

  Future<Either<Failure, KitchenStats>> getStats(String branchId);

  Future<Either<Failure, KitchenTicket>> ticketAction(
    String ticketId,
    TicketAction action, {
    String? note,
  });

  /// Item actions return nothing useful; callers refetch the board.
  Future<Either<Failure, void>> itemAction(
    String itemId,
    ItemAction action, {
    String? note,
  });

  Future<Either<Failure, KitchenTicket>> setPriority(
    String ticketId,
    TicketPriority priority,
  );

  Future<Either<Failure, KitchenTicket>> assignStaff(
    String ticketId,
    String staffId,
  );

  Future<Either<Failure, KitchenTicket>> unassignStaff(
    String ticketId,
    String staffId,
  );
}
