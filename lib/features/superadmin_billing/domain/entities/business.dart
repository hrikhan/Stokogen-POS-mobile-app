import 'package:equatable/equatable.dart';

class BusinessSummary extends Equatable {
  const BusinessSummary({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.contactPerson,
    required this.currency,
    required this.subscriptionStatus,
    required this.isActive,
    this.planName,
    this.isTrial = false,
    this.endDate,
  });
  final String id;
  final String name;
  final String email;
  final String phone;
  final String contactPerson;
  final String currency;
  final String subscriptionStatus; // active|grace|expired|suspended|none
  final bool isActive;
  final String? planName;
  final bool isTrial;
  final DateTime? endDate;
  @override
  List<Object?> get props => [
    id,
    name,
    subscriptionStatus,
    isActive,
    planName,
    endDate,
  ];
}

class UsageRow extends Equatable {
  const UsageRow({
    required this.label,
    required this.period,
    required this.used,
    required this.limit,
    required this.reached,
  });
  final String label;
  final String period;
  final int used;
  final int? limit;
  final bool reached;
  @override
  List<Object?> get props => [label, used, limit];
}

class InvoiceBrief extends Equatable {
  const InvoiceBrief({
    required this.id,
    required this.number,
    required this.status,
    required this.total,
    required this.balance,
    this.issuedAt,
  });
  final String id, number, status, total, balance;
  final DateTime? issuedAt;
  @override
  List<Object?> get props => [id, status, balance];
}

class AuditEntry extends Equatable {
  const AuditEntry({
    required this.action,
    required this.summary,
    required this.actor,
    this.at,
  });
  final String action, summary, actor;
  final DateTime? at;
  @override
  List<Object?> get props => [action, summary, at];
}

class BusinessInsights extends Equatable {
  const BusinessInsights({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.isActive,
    required this.suspensionReason,
    required this.joinedAt,
    required this.currency,
    required this.ownerEmail,
    required this.ownerLastLogin,
    required this.status,
    required this.planId,
    required this.planName,
    required this.isTrial,
    required this.billingCycle,
    required this.endDate,
    required this.daysLeft,
    required this.readOnly,
    required this.mrr,
    required this.usage,
    required this.currencySymbol,
    required this.totalBilled,
    required this.totalPaid,
    required this.outstanding,
    required this.lastPaymentText,
    required this.trialsGranted,
    required this.recentInvoices,
    required this.branches,
    required this.staff,
    required this.customers,
    required this.ordersTotal,
    required this.orders30d,
    required this.lastOrderAt,
    required this.audit,
  });

  final String id, name, email, phone, currency, ownerEmail;
  final bool isActive;
  final String? suspensionReason;
  final DateTime? joinedAt;
  final DateTime? ownerLastLogin;
  final String status;
  final String? planId, planName, billingCycle;
  final bool isTrial, readOnly;
  final DateTime? endDate;
  final int? daysLeft;
  final String? mrr;
  final List<UsageRow> usage;
  final String currencySymbol, totalBilled, totalPaid, outstanding;
  final String? lastPaymentText;
  final int trialsGranted;
  final List<InvoiceBrief> recentInvoices;
  final int branches, staff, customers, ordersTotal, orders30d;
  final DateTime? lastOrderAt;
  final List<AuditEntry> audit;

  bool get isSuspended => !isActive || status == 'suspended';

  @override
  List<Object?> get props => [
    id,
    name,
    status,
    planId,
    endDate,
    isActive,
    outstanding,
    totalPaid,
    readOnly,
  ];
}

class Plan extends Equatable {
  const Plan({
    required this.id,
    required this.name,
    required this.billingCycle,
    required this.price,
    this.symbol = '₹',
  });
  final String id, name, billingCycle, price, symbol;
  bool get isTrialPlan =>
      name.toLowerCase() == 'trail' || name.toLowerCase() == 'trial';
  String get label => '$name · $billingCycle';
  @override
  List<Object?> get props => [id];
}

class PaymentInput {
  const PaymentInput({
    required this.method,
    this.amount,
    this.reference,
    this.note,
  });
  final String method;
  final String? amount;
  final String? reference;
  final String? note;

  Map<String, dynamic> toJson() => {
    'method': method,
    if (amount != null && amount!.isNotEmpty) 'amount': amount,
    if (reference != null && reference!.isNotEmpty) 'reference': reference,
    if (note != null && note!.isNotEmpty) 'note': note,
  };
}

class RegisterBusinessInput {
  const RegisterBusinessInput({
    required this.email,
    required this.businessName,
    required this.contactPerson,
    required this.address,
    required this.phone,
    required this.businessEmail,
    this.website,
    this.timeZone,
    this.currency,
    this.planId,
    this.couponCode,
  });
  final String email,
      businessName,
      contactPerson,
      address,
      phone,
      businessEmail;
  final String? website, timeZone, currency, planId, couponCode;
}
