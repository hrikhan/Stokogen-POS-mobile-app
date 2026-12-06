import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/report_entities.dart';

abstract interface class ReportsRepository {
  Future<Either<Failure, SalesReport>> sales({
    required String branchId,
    required DateRange range,
    SalesGroupBy groupBy = SalesGroupBy.day,
  });

  Future<Either<Failure, PaymentsReport>> payments({
    required String branchId,
    required DateRange range,
  });

  Future<Either<Failure, TopItemsReport>> topItems({
    required String branchId,
    required DateRange range,
    TopItemsSort sort = TopItemsSort.revenue,
    int limit = 10,
  });

  Future<Either<Failure, InventoryReport>> inventory({
    required String branchId,
    required DateRange range,
  });

  Future<Either<Failure, PurchasesReport>> purchases({
    required String branchId,
    required DateRange range,
  });
}
