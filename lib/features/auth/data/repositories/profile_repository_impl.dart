import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._dio);
  final Dio _dio;

  @override
  Future<Either<Failure, String?>> getBusinessName() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/businesses/me/');
      final data = res.data?['data'];
      return Right(data is Map ? data['name'] as String? : null);
    } on DioException catch (e) {
      return Left(mapDioError(e));
    }
  }
}
