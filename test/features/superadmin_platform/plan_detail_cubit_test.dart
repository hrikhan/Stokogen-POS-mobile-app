import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/features/superadmin_platform/domain/entities/plan.dart';
import 'package:stokogen_mobile/features/superadmin_platform/domain/repositories/platform_repositories.dart';
import 'package:stokogen_mobile/features/superadmin_platform/domain/usecases/plan_usecases.dart';
import 'package:stokogen_mobile/features/superadmin_platform/presentation/bloc/plan_detail_cubit.dart';

class _Repo extends Mock implements PlansRepository {}

const _plan = Plan(
  id: 'p1',
  name: 'Business',
  billingCycle: 'monthly',
  description: 'd',
  price: '79.99',
  planOrderId: 2,
  limits: [
    PlanLimit(
      id: 'l1',
      code: 'branches',
      label: 'Branches',
      limitValue: 5,
      isUnlimited: false,
    ),
  ],
);

void main() {
  late _Repo repo;
  late PlanDetailCubit cubit;

  setUp(() {
    repo = _Repo();
    when(() => repo.get('p1')).thenAnswer((_) async => const Right(_plan));
    when(() => repo.limitTypes()).thenAnswer(
      (_) async => const Right([
        CodeLabel('branches', 'Branches'),
        CodeLabel('products', 'Products'),
      ]),
    );
    cubit = PlanDetailCubit(
      initial: _plan,
      getPlan: GetPlan(repo),
      limitTypes: GetLimitTypes(repo),
      createLimit: CreatePlanLimit(repo),
      updateLimit: UpdatePlanLimit(repo),
      deleteLimit: DeletePlanLimit(repo),
    );
  });

  test('available types exclude limits already on the plan', () async {
    await cubit.load();
    expect(cubit.state.availableTypes.map((t) => t.code), ['products']);
  });

  test('adding a limit reloads the plan and reports success', () async {
    when(
      () => repo.createLimit(planId: 'p1', code: 'products', value: null),
    ).thenAnswer(
      (_) async => const Right(
        PlanLimit(
          id: 'l2',
          code: 'products',
          label: 'Products',
          limitValue: null,
          isUnlimited: true,
        ),
      ),
    );
    final ok = await cubit.addLimit('products', null);
    expect(ok, isTrue);
    verify(() => repo.get('p1')).called(1);
    expect(cubit.state.feedback?.isError, isFalse);
  });
}
