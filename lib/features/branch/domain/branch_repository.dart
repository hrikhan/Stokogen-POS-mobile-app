import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import 'branch.dart';

abstract interface class BranchRepository {
  Future<Either<Failure, List<Branch>>> getBranches();
}
