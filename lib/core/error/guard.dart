import 'package:dartz/dartz.dart';

import 'error_mapper.dart';
import 'failures.dart';

/// Runs [body] and converts thrown transport errors into `Left(Failure)`.
Future<Either<Failure, T>> guardCall<T>(Future<T> Function() body) async {
  try {
    return Right(await body());
  } catch (e) {
    return Left(mapDioError(e));
  }
}
