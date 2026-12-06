import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../customers/domain/customer_entities.dart';
import '../../customers/domain/customer_usecases.dart';
import '../domain/money.dart';
import '../domain/order_entities.dart';
import '../domain/order_usecases.dart';

enum PaymentFormStatus { loading, ready, error, submitting, done }

/// Max points the customer may redeem on this order, from loyalty rules.
/// Server is the final authority; this only guides the cashier.
class PointsRules {
  const PointsRules({
    required this.maxPoints,
    required this.minPoints,
    required this.pointValue,
  });
  final int maxPoints;
  final int minPoints;
  final Money pointValue;

  Money valueOf(int points) => pointValue * points;
}

PointsRules? computePointsRules({
  required LoyaltySettings? settings,
  required Order order,
}) {
  if (settings == null || !settings.isEnabled || order.customer == null) {
    return null;
  }
  final value = Money.parse(settings.pointValue);
  if (!value.isPositive) return null;
  final due = order.due;
  // Max % of the bill payable with points (of payable, minus what points already paid).
  final alreadyByPoints = order.payments
      .where((p) => p.isCompleted && p.method == PaymentMethod.loyaltyPoints)
      .fold<Money>(Money.zero, (a, p) => a + p.amount);
  final maxMoney =
      Money((order.payable.cents * settings.maxRedeemPercent) ~/ 100) -
      alreadyByPoints;
  final cap = maxMoney.min(due).max(Money.zero);
  final byRules = cap.cents ~/ value.cents;
  final maxPoints = order.customer!.loyaltyPoints < byRules
      ? order.customer!.loyaltyPoints
      : byRules;
  return PointsRules(
    maxPoints: maxPoints,
    minPoints: settings.minRedeemPoints,
    pointValue: value,
  );
}

class PaymentState extends Equatable {
  const PaymentState({
    this.status = PaymentFormStatus.loading,
    this.order,
    this.settings,
    this.method = PaymentMethod.cash,
    this.amountText = '',
    this.tenderedText = '',
    this.reference = '',
    this.pointsText = '',
    this.error,
  });

  final PaymentFormStatus status;
  final Order? order;
  final LoyaltySettings? settings;
  final PaymentMethod method;
  final String amountText;
  final String tenderedText;
  final String reference;
  final String pointsText;
  final String? error;

  PointsRules? get rules => order == null
      ? null
      : computePointsRules(settings: settings, order: order!);

  int get points => int.tryParse(pointsText.trim()) ?? 0;
  Money get pointsValue => rules == null ? Money.zero : rules!.valueOf(points);

  /// Remaining after points are applied.
  Money get dueAfterPoints =>
      ((order?.due ?? Money.zero) - pointsValue).max(Money.zero);

  Money? get amount => Money.tryParseInput(amountText);
  Money? get tendered => Money.tryParseInput(tenderedText);

  /// Cash change to give back; zero unless method is cash and tendered > amount.
  Money get change {
    final a = amount;
    final t = tendered;
    if (method != PaymentMethod.cash ||
        a == null ||
        t == null ||
        t.cents <= a.cents) {
      return Money.zero;
    }
    return t - a;
  }

  bool get pointsCoverAll =>
      points > 0 && pointsValue.cents >= (order?.due.cents ?? 1 << 40);

  PaymentState copyWith({
    PaymentFormStatus? status,
    Order? order,
    LoyaltySettings? settings,
    PaymentMethod? method,
    String? amountText,
    String? tenderedText,
    String? reference,
    String? pointsText,
    String? error,
  }) => PaymentState(
    status: status ?? this.status,
    order: order ?? this.order,
    settings: settings ?? this.settings,
    method: method ?? this.method,
    amountText: amountText ?? this.amountText,
    tenderedText: tenderedText ?? this.tenderedText,
    reference: reference ?? this.reference,
    pointsText: pointsText ?? this.pointsText,
    error: error,
  );

  @override
  List<Object?> get props => [
    status,
    order,
    settings,
    method,
    amountText,
    tenderedText,
    reference,
    pointsText,
    error,
  ];
}

class PaymentCubit extends Cubit<PaymentState> {
  PaymentCubit({
    required this.orderId,
    required GetOrder getOrder,
    required GetLoyaltySettings getSettings,
    required AddPayment addPayment,
  }) : _get = getOrder,
       _settings = getSettings,
       _add = addPayment,
       super(const PaymentState());

  final String orderId;
  final GetOrder _get;
  final GetLoyaltySettings _settings;
  final AddPayment _add;

  Future<void> load() async {
    emit(state.copyWith(status: PaymentFormStatus.loading));
    final r = await _get(orderId);
    if (isClosed) return;
    await r.fold(
      (f) async => emit(
        state.copyWith(status: PaymentFormStatus.error, error: f.message),
      ),
      (order) async {
        // Settings are only needed when a customer is attached; failure is non-fatal.
        LoyaltySettings? ls;
        if (order.customer != null) {
          final s = await _settings();
          ls = s.fold((_) => null, (v) => v);
        }
        if (isClosed) return;
        emit(
          PaymentState(
            status: PaymentFormStatus.ready,
            order: order,
            settings: ls,
            amountText: order.due.api,
          ),
        );
      },
    );
  }

  void setMethod(PaymentMethod m) => emit(state.copyWith(method: m));
  void setAmount(String v) => emit(state.copyWith(amountText: v));
  void setTendered(String v) => emit(state.copyWith(tenderedText: v));
  void setReference(String v) => emit(state.copyWith(reference: v));

  void setPoints(String v) {
    final next = state.copyWith(pointsText: v);
    // Keep the money amount in step with what is left after points.
    emit(next.copyWith(amountText: next.dueAfterPoints.api));
  }

  void payAllDue() => emit(
    state.copyWith(amountText: state.dueAfterPoints.api, tenderedText: ''),
  );

  /// Client-side checks mirror server rules so the cashier gets instant feedback.
  String? validate() {
    final order = state.order;
    if (order == null) return 'Order not loaded.';
    if (order.due.isZero) return 'This order is already fully paid.';
    final rules = state.rules;
    final pts = state.points;
    if (pts > 0) {
      if (rules == null) return 'Loyalty points cannot be used on this order.';
      if (pts < rules.minPoints) {
        return 'Minimum ${rules.minPoints} points to redeem.';
      }
      if (pts > rules.maxPoints) {
        return 'You can use at most ${rules.maxPoints} points on this order.';
      }
    }
    if (state.pointsCoverAll) return null;
    final a = state.amount;
    if (a == null || !a.isPositive) return 'Enter an amount greater than zero.';
    if (a.cents > state.dueAfterPoints.cents) {
      return 'Amount is more than the due amount.';
    }
    if (state.method == PaymentMethod.loyaltyPoints) {
      return 'Use the points field for loyalty points.';
    }
    return null;
  }

  Future<void> submit() async {
    final err = validate();
    if (err != null) {
      emit(state.copyWith(error: err));
      return;
    }
    emit(state.copyWith(status: PaymentFormStatus.submitting));
    final pts = state.points;
    final PaymentRequest req;
    if (pts > 0 && state.pointsCoverAll) {
      req = PointsPaymentRequest(orderId, points: pts);
    } else if (pts > 0) {
      req = SplitPaymentRequest(
        orderId,
        points: pts,
        method: state.method,
        amount: state.amount,
        reference: state.reference,
      );
    } else {
      req = MoneyPaymentRequest(
        orderId,
        method: state.method,
        amount: state.amount!,
        reference: state.reference,
      );
    }
    final r = await _add(req);
    if (isClosed) return;
    await r.fold(
      (f) async => emit(
        state.copyWith(status: PaymentFormStatus.ready, error: f.message),
      ),
      (_) async {
        // Refetch to know whether the order is now fully paid.
        final o = await _get(orderId);
        if (isClosed) return;
        emit(
          state.copyWith(
            status: PaymentFormStatus.done,
            order: o.fold((_) => state.order, (v) => v),
          ),
        );
      },
    );
  }
}
