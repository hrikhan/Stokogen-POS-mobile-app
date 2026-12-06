import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/dashboard_summary.dart';

abstract interface class DashboardRepository {
  Future<Either<Failure, DashboardSummary>> getDashboard({
    required String branchId,
  });
}
