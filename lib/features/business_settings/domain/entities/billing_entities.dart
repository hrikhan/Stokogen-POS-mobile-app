import 'package:equatable/equatable.dart';

class SubscriptionInfo extends Equatable {
  const SubscriptionInfo({
    required this.planName,
    required this.finalPrice,
    required this.isTrial,
    required this.isActive,
    this.startDate,
    this.endDate,
    this.billingCycle,
  });

  final String planName;
  final String finalPrice;
  final bool isTrial;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? billingCycle;

  @override
  List<Object?> get props => [
    planName,
    finalPrice,
    isTrial,
    isActive,
    startDate,
    endDate,
    billingCycle,
  ];
}

class UsageLimit extends Equatable {
  const UsageLimit({
    required this.code,
    required this.label,
    required this.period,
    required this.used,
    required this.reached,
    this.limit,
  });

  final String code, label, period;
  final int used;

  /// Null = unlimited.
  final int? limit;
  final bool reached;

  double? get fraction =>
      limit == null || limit == 0 ? null : (used / limit!).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [code, label, period, used, limit, reached];
}

class PlanOption extends Equatable {
  const PlanOption({
    required this.id,
    required this.name,
    required this.billingCycle,
    required this.price,
    this.description,
    this.limits = const [],
  });

  final String id, name, billingCycle, price;
  final String? description;
  final List<PlanLimitLabel> limits;

  bool get isTrial =>
      name.toLowerCase() == 'trail' || name.toLowerCase() == 'trial';

  @override
  List<Object?> get props => [
    id,
    name,
    billingCycle,
    price,
    description,
    limits,
  ];
}

class PlanLimitLabel extends Equatable {
  const PlanLimitLabel(this.label, this.value, this.unlimited);
  final String label;
  final int? value;
  final bool unlimited;

  @override
  List<Object?> get props => [label, value, unlimited];
}

class InvoicePayment extends Equatable {
  const InvoicePayment({
    required this.kind,
    required this.amount,
    required this.method,
    this.reference,
    this.paidAt,
    this.note,
  });
  final String kind, amount, method;
  final String? reference, note;
  final DateTime? paidAt;

  bool get isRefund => kind == 'REFUND';

  @override
  List<Object?> get props => [kind, amount, method, reference, paidAt, note];
}

class Invoice extends Equatable {
  const Invoice({
    required this.id,
    required this.number,
    required this.kind,
    required this.status,
    required this.totalAmount,
    required this.amountPaid,
    required this.balanceDue,
    required this.currencySymbol,
    required this.isOverdue,
    this.planName,
    this.billingCycle,
    this.dueDate,
    this.issuedAt,
    this.periodStart,
    this.periodEnd,
    this.discountAmount = '0.00',
    this.couponCode,
    this.note,
    this.payments = const [],
  });

  final String id,
      number,
      kind,
      status,
      totalAmount,
      amountPaid,
      balanceDue,
      currencySymbol;
  final bool isOverdue;
  final String? planName, billingCycle, couponCode, note;
  final String discountAmount;
  final DateTime? dueDate, issuedAt, periodStart, periodEnd;
  final List<InvoicePayment> payments;

  bool get isOpenPlanRequest =>
      kind == 'PLAN_REQUEST' &&
      (status == 'UNPAID' || status == 'PARTIALLY_PAID');
  bool get canCancel => kind == 'PLAN_REQUEST' && status == 'UNPAID';

  @override
  List<Object?> get props => [
    id,
    number,
    kind,
    status,
    totalAmount,
    amountPaid,
    balanceDue,
    isOverdue,
    payments,
  ];
}

class PaymentInfo extends Equatable {
  const PaymentInfo({
    required this.companyName,
    required this.paymentInstructions,
    this.companyEmail,
    this.companyPhone,
    this.companyAddress,
    this.taxId,
    this.invoiceDueDays,
  });
  final String companyName, paymentInstructions;
  final String? companyEmail, companyPhone, companyAddress, taxId;
  final int? invoiceDueDays;

  @override
  List<Object?> get props => [
    companyName,
    paymentInstructions,
    companyEmail,
    companyPhone,
  ];
}

class CouponCheck extends Equatable {
  const CouponCheck({
    required this.code,
    required this.discountAmount,
    required this.finalPrice,
    required this.currencySymbol,
    this.discountType,
    this.discountValue,
  });
  final String code, discountAmount, finalPrice, currencySymbol;
  final String? discountType, discountValue;

  @override
  List<Object?> get props => [code, discountAmount, finalPrice];
}
