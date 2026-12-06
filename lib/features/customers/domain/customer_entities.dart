import 'package:equatable/equatable.dart';

class Customer extends Equatable {
  const Customer({
    required this.id,
    required this.fullName,
    required this.branchId,
    this.email = '',
    this.phone = '',
    this.address = '',
    this.loyaltyPoints = 0,
  });

  final String id;
  final String fullName;
  final String branchId;
  final String email;
  final String phone;
  final String address;
  final int loyaltyPoints;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : ''))
        .toUpperCase();
  }

  @override
  List<Object?> get props => [
    id,
    fullName,
    branchId,
    email,
    phone,
    address,
    loyaltyPoints,
  ];
}

class CustomerDraft extends Equatable {
  const CustomerDraft({
    required this.fullName,
    this.email = '',
    this.phone = '',
    this.address = '',
  });
  final String fullName;
  final String email;
  final String phone;
  final String address;

  @override
  List<Object?> get props => [fullName, email, phone, address];
}

class LoyaltySettings extends Equatable {
  const LoyaltySettings({
    required this.isEnabled,
    required this.earnPoints,
    required this.earnPerAmount,
    required this.pointValue,
    required this.minRedeemPoints,
    required this.maxRedeemPercent,
  });

  final bool isEnabled;
  final int earnPoints;
  final String earnPerAmount;
  final String pointValue;
  final int minRedeemPoints;
  final int maxRedeemPercent;

  /// Money value of [points] when redeemed.
  double valueOf(int points) => points * (double.tryParse(pointValue) ?? 0);

  @override
  List<Object?> get props => [
    isEnabled,
    earnPoints,
    earnPerAmount,
    pointValue,
    minRedeemPoints,
    maxRedeemPercent,
  ];
}

enum LoyaltyTxType {
  earn('Earned'),
  earnReversal('Earn reversed'),
  redeem('Redeemed'),
  redeemReturn('Redeem returned'),
  adjustment('Adjustment');

  const LoyaltyTxType(this.label);
  final String label;

  static LoyaltyTxType fromApi(String? v) => switch (v) {
    'EARN' => earn,
    'EARN_REVERSAL' => earnReversal,
    'REDEEM' => redeem,
    'REDEEM_RETURN' => redeemReturn,
    _ => adjustment,
  };
}

class LoyaltyTransaction extends Equatable {
  const LoyaltyTransaction({
    required this.id,
    required this.type,
    required this.points,
    required this.balanceAfter,
    required this.createdAt,
    this.orderNumber = '',
    this.note = '',
    this.createdBy = '',
  });

  final String id;
  final LoyaltyTxType type;
  final int points;
  final int balanceAfter;
  final DateTime? createdAt;
  final String orderNumber;
  final String note;
  final String createdBy;

  @override
  List<Object?> get props => [
    id,
    type,
    points,
    balanceAfter,
    createdAt,
    orderNumber,
    note,
    createdBy,
  ];
}
