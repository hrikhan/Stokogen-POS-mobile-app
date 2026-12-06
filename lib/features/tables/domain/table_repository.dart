import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import 'table_entities.dart';

abstract interface class TableRepository {
  Future<Either<Failure, List<DiningTable>>> getTables(String branchId);
  Future<Either<Failure, DiningTable>> saveTable(
    String branchId,
    TableDraft draft, {
    String? tableId,
  });
  Future<Either<Failure, Unit>> deleteTable(String tableId);

  /// Frees an occupied table after guests leave. The backend only allows it
  /// once the order's kitchen ticket is Served/Cancelled; the failure message
  /// carries the server's explanation.
  Future<Either<Failure, Unit>> releaseTable(String tableId);
}
