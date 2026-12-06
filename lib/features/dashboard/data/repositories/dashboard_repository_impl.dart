import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../models/dashboard_mapper.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this._dio);
  final Dio _dio;

  @override
  Future<Either<Failure, DashboardSummary>> getDashboard({
    required String branchId,
  }) async {
    try {
      final res = await _dio.get<dynamic>(
        '/api/reports/dashboard/',
        queryParameters: {'branch_id': branchId},
      );
      return Right(dashboardFrom(unwrapObject(res)));
    } on DioException catch (e) {
      return Left(mapDioError(e));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}
