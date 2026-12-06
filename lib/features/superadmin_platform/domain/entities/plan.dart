import 'package:equatable/equatable.dart';

/// `{code, label}` pair used for plan types, limit types and audit actions.
class CodeLabel extends Equatable {
  const CodeLabel(this.code, this.label);
  final String code;
  final String label;

  @override
  List<Object?> get props => [code, label];
}

class PlanLimit extends Equatable {
  const PlanLimit({
    required this.id,
    required this.code,
    required this.label,
    required this.limitValue,
    required this.isUnlimited,
  });

  final String id;
  final String code;
  final String label;

  /// `null` means unlimited.
  final int? limitValue;
  final bool isUnlimited;

  @override
  List<Object?> get props => [id, code, label, limitValue, isUnlimited];
}

class Plan extends Equatable {
  const Plan({
    required this.id,
    required this.name,
    required this.billingCycle,
    required this.description,
    required this.price,
    required this.planOrderId,
    this.limits = const [],
  });

  final String id;
  final String name;

  /// `monthly` or `yearly`.
  final String billingCycle;
  final String description;

  /// Decimal string, e.g. `"79.99"` (platform currency is INR).
  final String price;
  final int planOrderId;
  final List<PlanLimit> limits;

  @override
  List<Object?> get props => [
    id,
    name,
    billingCycle,
    description,
    price,
    planOrderId,
    limits,
  ];
}

/// Input for creating / updating a plan.
class PlanDraft extends Equatable {
  const PlanDraft({
    required this.name,
    required this.billingCycle,
    required this.description,
    required this.price,
    required this.planOrderId,
  });

  final String name;
  final String billingCycle;
  final String description;
  final String price;
  final int planOrderId;

  @override
  List<Object?> get props => [
    name,
    billingCycle,
    description,
    price,
    planOrderId,
  ];
}
