import 'package:equatable/equatable.dart';

class PlanRef extends Equatable {
  const PlanRef(this.id, this.name);
  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

class Coupon extends Equatable {
  const Coupon({
    required this.id,
    required this.code,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.plans,
    required this.appliesToAllPlans,
    required this.usedCount,
    required this.isActive,
    this.validFrom,
    this.validUntil,
    this.usageLimit,
  });

  final String id;
  final String code;
  final String description;

  /// `percentage` or `fixed`.
  final String discountType;
  final String discountValue;
  final List<PlanRef> plans;
  final bool appliesToAllPlans;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final int? usageLimit;
  final int usedCount;
  final bool isActive;

  bool get isPercentage => discountType == 'percentage';

  @override
  List<Object?> get props => [
    id,
    code,
    description,
    discountType,
    discountValue,
    plans,
    appliesToAllPlans,
    validFrom,
    validUntil,
    usageLimit,
    usedCount,
    isActive,
  ];
}

class CouponDraft extends Equatable {
  const CouponDraft({
    required this.code,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.planIds,
    required this.isActive,
    this.validFrom,
    this.validUntil,
    this.usageLimit,
  });

  final String code;
  final String description;
  final String discountType;
  final String discountValue;
  final List<String> planIds;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final int? usageLimit;
  final bool isActive;

  @override
  List<Object?> get props => [
    code,
    description,
    discountType,
    discountValue,
    planIds,
    validFrom,
    validUntil,
    usageLimit,
    isActive,
  ];
}

class CouponValidation extends Equatable {
  const CouponValidation({
    required this.couponCode,
    required this.planName,
    required this.discountAmount,
    required this.finalPrice,
  });

  final String couponCode;
  final String planName;
  final String discountAmount;
  final String finalPrice;

  @override
  List<Object?> get props => [couponCode, planName, discountAmount, finalPrice];
}
