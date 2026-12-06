import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/guard.dart';
import '../domain/table_entities.dart';
import '../domain/table_repository.dart';
import 'table_remote_data_source.dart';

class TableRepositoryImpl implements TableRepository {
  const TableRepositoryImpl(this._remote);
  final TableRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<DiningTable>>> getTables(String branchId) =>
      guardCall(() => _remote.list(branchId));

  @override
  Future<Either<Failure, DiningTable>> saveTable(
    String branchId,
    TableDraft d, {
    String? tableId,
  }) => guardCall(() {
    final body = {
      'table_number': d.number,
      'capacity': d.capacity,
      'table_location': d.location.api,
    };
    return tableId == null
        ? _remote.create({'branch_id': branchId, ...body})
        : _remote.update(tableId, body);
  });

  @override
  Future<Either<Failure, Unit>> deleteTable(String tableId) =>
      guardCall(() async {
        await _remote.delete(tableId);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> releaseTable(String tableId) async {
    final lookup = await guardCall(() => _remote.latestOrderId(tableId));
    return lookup.fold(Left.new, (orderId) async {
      if (orderId == null) {
        return const Left(
          NotFoundFailure('No open order found for this table.'),
        );
      }
      return guardCall(() async {
        await _remote.releaseOrderTables(orderId);
        return unit;
      });
    });
  }
}
