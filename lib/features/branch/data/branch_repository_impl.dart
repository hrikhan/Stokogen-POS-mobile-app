import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/paginated.dart';
import '../domain/branch.dart';
import '../domain/branch_repository.dart';

class BranchRepositoryImpl implements BranchRepository {
  BranchRepositoryImpl(this._dio);
  final Dio _dio;

  static Branch _from(JsonMap j) {
    final business = j['business'];
    var currency = '';
    if (business is Map) {
      final c = business['currency'];
      currency = c is Map ? '${c['code'] ?? ''}' : '${c ?? ''}';
    }
    return Branch(
      id: j['id'] as String,
      name: (j['name'] ?? '') as String,
      timeZone: (j['effective_time_zone'] ?? j['time_zone'] ?? 'UTC') as String,
      vatPercent: '${j['vat_tax_percentage'] ?? '0.00'}',
      currencyCode: currency,
      address: j['address'] as String?,
      phone: j['phone_number'] as String?,
      status: (j['status'] ?? 'active') as String,
      openingTime: j['opening_time'] as String?,
      closingTime: j['closing_time'] as String?,
    );
  }

  @override
  Future<Either<Failure, List<Branch>>> getBranches() async {
    try {
      return Right(await getAll(_dio, '/api/branches/', fromJson: _from));
    } on DioException catch (e) {
      return Left(mapDioError(e));
    }
  }
}
