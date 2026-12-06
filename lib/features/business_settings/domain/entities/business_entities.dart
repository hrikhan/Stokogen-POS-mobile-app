import 'package:equatable/equatable.dart';

class Business extends Equatable {
  const Business({
    required this.id,
    required this.name,
    required this.contactPerson,
    required this.address,
    required this.phone,
    required this.email,
    required this.timeZone,
    required this.currency,
    required this.currencySymbol,
    this.website,
    this.logoUrl,
    this.subscriptionStatus,
  });

  final String id,
      name,
      contactPerson,
      address,
      phone,
      email,
      timeZone,
      currency,
      currencySymbol;
  final String? website;
  final String? logoUrl;
  final String? subscriptionStatus;

  @override
  List<Object?> get props => [
    id,
    name,
    contactPerson,
    address,
    phone,
    email,
    website,
    logoUrl,
    timeZone,
    currency,
    currencySymbol,
  ];
}

/// Editable business fields (PATCH). Null = leave unchanged.
class BusinessUpdate {
  const BusinessUpdate({
    this.name,
    this.contactPerson,
    this.address,
    this.phone,
    this.email,
    this.website,
    this.timeZone,
    this.currency,
  });
  final String? name,
      contactPerson,
      address,
      phone,
      email,
      website,
      timeZone,
      currency;
}

/// A code + label option (time zones, currencies).
class RefOption extends Equatable {
  const RefOption(this.code, this.label, {this.symbol = ''});
  final String code;
  final String label;
  final String symbol;

  @override
  List<Object?> get props => [code, label, symbol];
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

class BranchDetail extends Equatable {
  const BranchDetail({
    required this.id,
    required this.name,
    required this.status,
    required this.vatPercent,
    required this.timeZone,
    required this.effectiveTimeZone,
    this.address,
    this.phone,
    this.mapUrl,
    this.openingTime,
    this.closingTime,
    this.managerName,
  });

  final String id, name, status, vatPercent, timeZone, effectiveTimeZone;
  final String? address, phone, mapUrl, openingTime, closingTime, managerName;

  bool get isActive => status == 'active';

  @override
  List<Object?> get props => [
    id,
    name,
    status,
    vatPercent,
    timeZone,
    effectiveTimeZone,
    address,
    phone,
    mapUrl,
    openingTime,
    closingTime,
    managerName,
  ];
}

/// Create/update payload. Times are `HH:mm:ss`, VAT is a decimal string.
class BranchInput {
  const BranchInput({
    required this.name,
    this.address,
    this.phone,
    this.mapUrl,
    this.openingTime,
    this.closingTime,
    this.vatPercent,
    this.timeZone = '',
    this.status = 'active',
  });
  final String name;
  final String? address, phone, mapUrl, openingTime, closingTime, vatPercent;
  final String timeZone;
  final String status;
}
