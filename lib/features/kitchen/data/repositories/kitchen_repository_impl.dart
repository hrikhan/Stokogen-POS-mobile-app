import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/kitchen_entities.dart';
import '../../domain/repositories/kitchen_repository.dart';
import '../datasources/kitchen_remote_data_source.dart';

class KitchenRepositoryImpl implements KitchenRepository {
  const KitchenRepositoryImpl(this._remote);
  final KitchenRemoteDataSource _remote;

  Future<Either<Failure, T>> _run<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on DioException catch (e) {
      return Left(mapDioError(e));
    }
  }

  @override
  Future<Either<Failure, List<KitchenTicket>>> getTickets(String branchId) =>
      _run(() => _remote.tickets(branchId));

  @override
  Future<Either<Failure, KitchenStats>> getStats(String branchId) =>
      _run(() => _remote.stats(branchId));

  @override
  Future<Either<Failure, KitchenTicket>> ticketAction(
    String id,
    TicketAction a, {
    String? note,
  }) => _run(() => _remote.ticketAction(id, a, note));

  /// Item actions return the item only; the parent ticket is refetched by the caller.
  @override
  Future<Either<Failure, void>> itemAction(
    String itemId,
    ItemAction a, {
    String? note,
  }) => _run(() => _remote.itemAction(itemId, a, note));

  @override
  Future<Either<Failure, KitchenTicket>> setPriority(
    String id,
    TicketPriority p,
  ) => _run(() => _remote.setPriority(id, p));

  @override
  Future<Either<Failure, KitchenTicket>> assignStaff(
    String id,
    String staffId,
  ) => _run(() => _remote.assign(id, staffId, assign: true));

  @override
  Future<Either<Failure, KitchenTicket>> unassignStaff(
    String id,
    String staffId,
  ) => _run(() => _remote.assign(id, staffId, assign: false));
}
