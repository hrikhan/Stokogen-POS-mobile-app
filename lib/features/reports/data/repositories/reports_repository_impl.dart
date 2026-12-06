import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/report_entities.dart';
import '../../domain/repositories/reports_repository.dart';
import '../datasources/reports_remote_data_source.dart';
import '../models/report_mappers.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  const ReportsRepositoryImpl(this._remote);
  final ReportsRemoteDataSource _remote;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } on DioException catch (e) {
      return Left(mapDioError(e));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, SalesReport>> sales({
    required String branchId,
    required DateRange range,
    SalesGroupBy groupBy = SalesGroupBy.day,
  }) => _guard(
    () async => salesFrom(await _remote.sales(branchId, range, groupBy)),
  );

  @override
  Future<Either<Failure, PaymentsReport>> payments({
    required String branchId,
    required DateRange range,
  }) =>
      _guard(() async => paymentsFrom(await _remote.payments(branchId, range)));

  @override
  Future<Either<Failure, TopItemsReport>> topItems({
    required String branchId,
    required DateRange range,
    TopItemsSort sort = TopItemsSort.revenue,
    int limit = 10,
  }) => _guard(
    () async =>
        topItemsFrom(await _remote.topItems(branchId, range, sort, limit)),
  );

  @override
  Future<Either<Failure, InventoryReport>> inventory({
    required String branchId,
    required DateRange range,
  }) => _guard(
    () async => inventoryFrom(await _remote.inventory(branchId, range)),
  );

  @override
  Future<Either<Failure, PurchasesReport>> purchases({
    required String branchId,
    required DateRange range,
  }) => _guard(
    () async => purchasesFrom(await _remote.purchases(branchId, range)),
  );
}
