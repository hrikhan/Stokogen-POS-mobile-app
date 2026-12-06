import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/business.dart';
import '../../domain/usecases/billing_usecases.dart';
import 'notice.dart';

enum DetailStatus { loading, success, error }

class BusinessDetailState extends Equatable {
  const BusinessDetailState({
    this.status = DetailStatus.loading,
    this.insights,
    this.plans = const [],
    this.error,
    this.busy = false,
    this.notice,
  });
  final DetailStatus status;
  final BusinessInsights? insights;
  final List<Plan> plans;
  final String? error;

  /// True while an action (change plan, suspend…) is in flight: updating state.
  final bool busy;
  final Notice? notice;

  BusinessDetailState copyWith({
    DetailStatus? status,
    BusinessInsights? insights,
    List<Plan>? plans,
    String? error,
    bool? busy,
    Notice? notice,
  }) => BusinessDetailState(
    status: status ?? this.status,
    insights: insights ?? this.insights,
    plans: plans ?? this.plans,
    error: error,
    busy: busy ?? this.busy,
    notice: notice ?? this.notice,
  );

  @override
  List<Object?> get props => [status, insights, plans, error, busy, notice];
}

class BusinessDetailCubit extends Cubit<BusinessDetailState> {
  BusinessDetailCubit(
    this.businessId,
    this._insights,
    this._plans,
    this._change,
    this._trial,
    this._extend,
    this._suspend,
    this._reactivate,
    this._resend,
  ) : super(const BusinessDetailState());

  final String businessId;
  final GetBusinessInsights _insights;
  final GetPlans _plans;
  final ChangeSubscription _change;
  final GrantTrial _trial;
  final ExtendSubscription _extend;
  final SuspendBusiness _suspend;
  final ReactivateBusiness _reactivate;
  final ResendLoginDetails _resend;
  int _n = 0;

  Future<void> load() async {
    emit(state.copyWith(status: DetailStatus.loading));
    final r = await _insights(businessId);
    r.fold(
      (f) => emit(state.copyWith(status: DetailStatus.error, error: f.message)),
      (i) => emit(state.copyWith(status: DetailStatus.success, insights: i)),
    );
    if (state.plans.isEmpty) {
      (await _plans()).fold((_) {}, (p) => emit(state.copyWith(plans: p)));
    }
  }

  Future<bool> _run(Future<Either<Failure, String>> Function() action) async {
    if (state.busy) return false;
    emit(state.copyWith(busy: true));
    final r = await action();
    var ok = false;
    await r.fold(
      (f) async => emit(
        state.copyWith(
          busy: false,
          notice: Notice(++_n, f.message, error: true),
        ),
      ),
      (msg) async {
        ok = true;
        emit(state.copyWith(busy: false, notice: Notice(++_n, msg)));
        final fresh = await _insights(businessId);
        fresh.fold((_) {}, (i) => emit(state.copyWith(insights: i)));
      },
    );
    return ok;
  }

  Future<bool> changeSubscription({
    required String planId,
    String? coupon,
    PaymentInput? payment,
  }) => _run(
    () => _change(
      businessId,
      planId: planId,
      couponCode: coupon,
      payment: payment,
    ),
  );

  Future<bool> grantTrial({required String planId, required int days}) =>
      _run(() => _trial(businessId, planId: planId, days: days));

  Future<bool> extend({required int days, String? reason}) =>
      _run(() => _extend(businessId, days: days, reason: reason));

  Future<bool> suspend(String reason) =>
      _run(() => _suspend(businessId, reason: reason));

  Future<bool> reactivate() => _run(() => _reactivate(businessId));

  Future<bool> resendLogin() => _run(() => _resend(businessId));
}
