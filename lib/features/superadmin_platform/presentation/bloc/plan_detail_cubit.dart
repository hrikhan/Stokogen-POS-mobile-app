import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/plan.dart';
import '../../domain/usecases/plan_usecases.dart';
import 'paged_list_cubit.dart';

class PlanDetailState extends Equatable {
  const PlanDetailState({
    required this.plan,
    this.loading = false,
    this.mutating = false,
    this.error,
    this.feedback,
    this.limitTypes = const [],
  });

  final Plan plan;
  final bool loading;
  final bool mutating;
  final String? error;
  final Feedback? feedback;
  final List<CodeLabel> limitTypes;

  PlanDetailState copyWith({
    Plan? plan,
    bool? loading,
    bool? mutating,
    String? error,
    Feedback? feedback,
    List<CodeLabel>? limitTypes,
  }) => PlanDetailState(
    plan: plan ?? this.plan,
    loading: loading ?? this.loading,
    mutating: mutating ?? this.mutating,
    error: error,
    feedback: feedback ?? this.feedback,
    limitTypes: limitTypes ?? this.limitTypes,
  );

  /// Limit codes that can still be added (one limit per code per plan).
  List<CodeLabel> get availableTypes {
    final used = plan.limits.map((l) => l.code).toSet();
    return limitTypes.where((t) => !used.contains(t.code)).toList();
  }

  @override
  List<Object?> get props => [
    plan,
    loading,
    mutating,
    error,
    feedback,
    limitTypes,
  ];
}

/// A plan and its limits (limits are separate resources).
class PlanDetailCubit extends Cubit<PlanDetailState> {
  PlanDetailCubit({
    required Plan initial,
    required GetPlan getPlan,
    required GetLimitTypes limitTypes,
    required CreatePlanLimit createLimit,
    required UpdatePlanLimit updateLimit,
    required DeletePlanLimit deleteLimit,
  }) : _get = getPlan,
       _types = limitTypes,
       _create = createLimit,
       _update = updateLimit,
       _delete = deleteLimit,
       super(PlanDetailState(plan: initial));

  final GetPlan _get;
  final GetLimitTypes _types;
  final CreatePlanLimit _create;
  final UpdatePlanLimit _update;
  final DeletePlanLimit _delete;
  int _fb = 0;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    final plan = await _get(state.plan.id);
    final types = await _types();
    emit(
      state.copyWith(
        loading: false,
        plan: plan.getOrElse(() => state.plan),
        limitTypes: types.getOrElse(() => state.limitTypes),
        error: plan.fold((f) => f.message, (_) => null),
      ),
    );
  }

  Future<bool> addLimit(String code, int? value) => _run(
    () => _create(planId: state.plan.id, code: code, value: value),
    'Limit added',
  );

  Future<bool> editLimit(PlanLimit l, int? value) =>
      _run(() => _update(l.id, value: value), 'Limit updated');

  Future<bool> removeLimit(PlanLimit l) =>
      _run(() => _delete(l.id), 'Limit removed');

  Future<bool> _run(
    Future<Either<Failure, Object?>> Function() action,
    String success,
  ) async {
    emit(state.copyWith(mutating: true));
    final r = await action();
    emit(
      state.copyWith(
        mutating: false,
        feedback: Feedback(
          ++_fb,
          r.fold((f) => f.message, (_) => success),
          isError: r.isLeft(),
        ),
      ),
    );
    if (r.isRight()) await load();
    return r.isRight();
  }
}
