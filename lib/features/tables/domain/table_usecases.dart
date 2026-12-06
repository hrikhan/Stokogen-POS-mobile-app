import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import 'table_entities.dart';
import 'table_repository.dart';

class GetTables {
  const GetTables(this._r);
  final TableRepository _r;
  Future<Either<Failure, List<DiningTable>>> call(String branchId) =>
      _r.getTables(branchId);
}

class SaveTable {
  const SaveTable(this._r);
  final TableRepository _r;
  Future<Either<Failure, DiningTable>> call(
    String branchId,
    TableDraft d, {
    String? tableId,
  }) => _r.saveTable(branchId, d, tableId: tableId);
}

class DeleteTable {
  const DeleteTable(this._r);
  final TableRepository _r;
  Future<Either<Failure, Unit>> call(String tableId) => _r.deleteTable(tableId);
}

class ReleaseTable {
  const ReleaseTable(this._r);
  final TableRepository _r;
  Future<Either<Failure, Unit>> call(String tableId) =>
      _r.releaseTable(tableId);
}
