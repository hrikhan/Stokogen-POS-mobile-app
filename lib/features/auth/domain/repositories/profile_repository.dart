import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';

abstract interface class ProfileRepository {
  /// Name of the signed-in user's business (not available to super admins).
  Future<Either<Failure, String?>> getBusinessName();
}
