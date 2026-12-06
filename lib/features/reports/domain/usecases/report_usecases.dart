import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/report_entities.dart';
import '../repositories/reports_repository.dart';

class GetSalesReport {
  const GetSalesReport(this._repo);
  final ReportsRepository _repo;
  Future<Either<Failure, SalesReport>> call({
    required String branchId,
    required DateRange range,
    SalesGroupBy groupBy = SalesGroupBy.day,
  }) => _repo.sales(branchId: branchId, range: range, groupBy: groupBy);
}

class GetPaymentsReport {
  const GetPaymentsReport(this._repo);
  final ReportsRepository _repo;
  Future<Either<Failure, PaymentsReport>> call({
    required String branchId,
    required DateRange range,
  }) => _repo.payments(branchId: branchId, range: range);
}

class GetTopItemsReport {
  const GetTopItemsReport(this._repo);
  final ReportsRepository _repo;
  Future<Either<Failure, TopItemsReport>> call({
    required String branchId,
    required DateRange range,
    TopItemsSort sort = TopItemsSort.revenue,
    int limit = 10,
  }) => _repo.topItems(
    branchId: branchId,
    range: range,
    sort: sort,
    limit: limit,
  );
}

class GetInventoryReport {
  const GetInventoryReport(this._repo);
  final ReportsRepository _repo;
  Future<Either<Failure, InventoryReport>> call({
    required String branchId,
    required DateRange range,
  }) => _repo.inventory(branchId: branchId, range: range);
}

class GetPurchasesReport {
  const GetPurchasesReport(this._repo);
  final ReportsRepository _repo;
  Future<Either<Failure, PurchasesReport>> call({
    required String branchId,
    required DateRange range,
  }) => _repo.purchases(branchId: branchId, range: range);
}
