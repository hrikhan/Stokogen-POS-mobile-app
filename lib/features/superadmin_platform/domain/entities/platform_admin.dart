import 'package:equatable/equatable.dart';

class AuditEntry extends Equatable {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.actionDisplay,
    required this.summary,
    required this.actorEmail,
    required this.details,
    this.businessName,
    this.targetType,
    this.createdAt,
  });

  final String id;
  final String action;
  final String actionDisplay;
  final String summary;
  final String actorEmail;
  final String? businessName;
  final String? targetType;
  final Map<String, Object?> details;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    action,
    actionDisplay,
    summary,
    actorEmail,
    businessName,
    targetType,
    details,
    createdAt,
  ];
}

class SuperAdminAccount extends Equatable {
  const SuperAdminAccount({
    required this.id,
    required this.email,
    required this.isActive,
    this.lastLogin,
    this.dateJoined,
  });

  final String id;
  final String email;
  final bool isActive;
  final DateTime? lastLogin;
  final DateTime? dateJoined;

  @override
  List<Object?> get props => [id, email, isActive, lastLogin, dateJoined];
}

/// Values actually used by the server (settings fall back to `.env` defaults).
class EffectiveSettings extends Equatable {
  const EffectiveSettings({
    required this.trialDefaultDays,
    required this.trialMaxDays,
    required this.graceDays,
    required this.invoiceDueDays,
    required this.reminderDays,
    required this.invoiceReminderDays,
  });

  final int trialDefaultDays;
  final int trialMaxDays;
  final int graceDays;
  final int invoiceDueDays;
  final List<int> reminderDays;
  final List<int> invoiceReminderDays;

  @override
  List<Object?> get props => [
    trialDefaultDays,
    trialMaxDays,
    graceDays,
    invoiceDueDays,
    reminderDays,
    invoiceReminderDays,
  ];
}

class PlatformSettings extends Equatable {
  const PlatformSettings({
    required this.trialDefaultDays,
    required this.trialMaxDays,
    required this.graceDays,
    required this.reminderDays,
    required this.invoiceDueDays,
    required this.invoiceReminderDays,
    required this.companyName,
    required this.companyAddress,
    required this.companyEmail,
    required this.companyPhone,
    required this.taxId,
    required this.paymentInstructions,
    required this.currencySymbol,
    required this.effective,
    this.updatedByEmail,
    this.updatedAt,
  });

  /// `null` = use the server default.
  final int? trialDefaultDays;
  final int? trialMaxDays;
  final int? graceDays;
  final int? invoiceDueDays;

  /// Comma separated whole numbers; empty = server default.
  final String reminderDays;
  final String invoiceReminderDays;
  final String companyName;
  final String companyAddress;
  final String companyEmail;
  final String companyPhone;
  final String taxId;
  final String paymentInstructions;
  final String currencySymbol;
  final EffectiveSettings effective;
  final String? updatedByEmail;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [
    trialDefaultDays,
    trialMaxDays,
    graceDays,
    reminderDays,
    invoiceDueDays,
    invoiceReminderDays,
    companyName,
    companyAddress,
    companyEmail,
    companyPhone,
    taxId,
    paymentInstructions,
    currencySymbol,
    effective,
    updatedByEmail,
    updatedAt,
  ];
}
