import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/billing_entities.dart';
import '../../domain/usecases/settings_usecases.dart';

class PlanRequestState extends Equatable {
  const PlanRequestState({
    this.loading = true,
    this.plans = const [],
    this.selected,
    this.coupon,
    this.couponError,
    this.checkingCoupon = false,
    this.submitting = false,
    this.error,
    this.created,
  });

  final bool loading;
  final List<PlanOption> plans;
  final PlanOption? selected;
  final CouponCheck? coupon;
  final String? couponError;
  final bool checkingCoupon;
  final bool submitting;
  final String? error;

  /// Set once the invoice is created.
  final Invoice? created;

  PlanRequestState copyWith({
    bool? loading,
    List<PlanOption>? plans,
    PlanOption? selected,
    CouponCheck? coupon,
    String? couponError,
    bool? checkingCoupon,
    bool? submitting,
    String? error,
    Invoice? created,
    bool clearCoupon = false,
    bool clearCouponError = false,
    bool clearError = false,
  }) => PlanRequestState(
    loading: loading ?? this.loading,
    plans: plans ?? this.plans,
    selected: selected ?? this.selected,
    coupon: clearCoupon ? null : (coupon ?? this.coupon),
    couponError: clearCouponError ? null : (couponError ?? this.couponError),
    checkingCoupon: checkingCoupon ?? this.checkingCoupon,
    submitting: submitting ?? this.submitting,
    error: clearError ? null : (error ?? this.error),
    created: created ?? this.created,
  );

  @override
  List<Object?> get props => [
    loading,
    plans,
    selected,
    coupon,
    couponError,
    checkingCoupon,
    submitting,
    error,
    created,
  ];
}

class PlanRequestCubit extends Cubit<PlanRequestState> {
  PlanRequestCubit({
    required GetPlans plans,
    required ValidateCoupon validate,
    required RequestPlan request,
  }) : _plans = plans,
       _validate = validate,
       _request = request,
       super(const PlanRequestState());

  final GetPlans _plans;
  final ValidateCoupon _validate;
  final RequestPlan _request;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    final r = await _plans();
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loading: false, error: f.message)),
      (p) => emit(state.copyWith(loading: false, plans: p)),
    );
  }

  void select(PlanOption plan) => emit(
    state.copyWith(
      selected: plan,
      clearCoupon: true,
      clearCouponError: true,
      clearError: true,
    ),
  );

  Future<void> applyCoupon(String code) async {
    final plan = state.selected;
    final c = code.trim();
    if (plan == null || c.isEmpty) return;
    emit(
      state.copyWith(
        checkingCoupon: true,
        clearCouponError: true,
        clearCoupon: true,
      ),
    );
    final r = await _validate(code: c, planId: plan.id);
    if (isClosed) return;
    r.fold(
      (f) =>
          emit(state.copyWith(checkingCoupon: false, couponError: f.message)),
      (v) => emit(state.copyWith(checkingCoupon: false, coupon: v)),
    );
  }

  void removeCoupon() =>
      emit(state.copyWith(clearCoupon: true, clearCouponError: true));

  Future<void> submit() async {
    final plan = state.selected;
    if (plan == null || state.submitting) return;
    emit(state.copyWith(submitting: true, clearError: true));
    final r = await _request(planId: plan.id, couponCode: state.coupon?.code);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(submitting: false, error: f.message)),
      (inv) => emit(state.copyWith(submitting: false, created: inv)),
    );
  }
}
