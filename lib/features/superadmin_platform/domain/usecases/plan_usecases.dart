import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/plan.dart';
import '../repositories/platform_repositories.dart';

class ListPlans {
  const ListPlans(this._r);
  final PlansRepository _r;
  Future<Either<Failure, Paginated<Plan>>> call({
    int page = 1,
    String? search,
  }) => _r.list(page: page, search: search);
}

class ListAllPlans {
  const ListAllPlans(this._r);
  final PlansRepository _r;
  Future<Either<Failure, List<Plan>>> call() => _r.listAll();
}

class GetPlan {
  const GetPlan(this._r);
  final PlansRepository _r;
  Future<Either<Failure, Plan>> call(String id) => _r.get(id);
}

class CreatePlan {
  const CreatePlan(this._r);
  final PlansRepository _r;
  Future<Either<Failure, Plan>> call(PlanDraft d) => _r.create(d);
}

class UpdatePlan {
  const UpdatePlan(this._r);
  final PlansRepository _r;
  Future<Either<Failure, Plan>> call(String id, PlanDraft d) =>
      _r.update(id, d);
}

class DeletePlan {
  const DeletePlan(this._r);
  final PlansRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.delete(id);
}

class GetPlanTypes {
  const GetPlanTypes(this._r);
  final PlansRepository _r;
  Future<Either<Failure, List<CodeLabel>>> call() => _r.planTypes();
}

class GetLimitTypes {
  const GetLimitTypes(this._r);
  final PlansRepository _r;
  Future<Either<Failure, List<CodeLabel>>> call() => _r.limitTypes();
}

class CreatePlanLimit {
  const CreatePlanLimit(this._r);
  final PlansRepository _r;
  Future<Either<Failure, PlanLimit>> call({
    required String planId,
    required String code,
    int? value,
  }) => _r.createLimit(planId: planId, code: code, value: value);
}

class UpdatePlanLimit {
  const UpdatePlanLimit(this._r);
  final PlansRepository _r;
  Future<Either<Failure, PlanLimit>> call(String id, {int? value}) =>
      _r.updateLimit(id, value: value);
}

class DeletePlanLimit {
  const DeletePlanLimit(this._r);
  final PlansRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.deleteLimit(id);
}
