import 'package:equatable/equatable.dart';

enum InvoiceStatus {
  unpaid,
  partiallyPaid,
  paid,
  voided,
  refunded;

  static InvoiceStatus parse(String? v) => switch (v) {
    'PARTIALLY_PAID' => partiallyPaid,
    'PAID' => paid,
    'VOID' => voided,
    'REFUNDED' => refunded,
    _ => unpaid,
  };

  String get api => switch (this) {
    unpaid => 'UNPAID',
    partiallyPaid => 'PARTIALLY_PAID',
    paid => 'PAID',
    voided => 'VOID',
    refunded => 'REFUNDED',
  };

  String get label => switch (this) {
    unpaid => 'Unpaid',
    partiallyPaid => 'Partially paid',
    paid => 'Paid',
    voided => 'Void',
    refunded => 'Refunded',
  };

  bool get isOpen => this == unpaid || this == partiallyPaid;
}

class PaymentEntry extends Equatable {
  const PaymentEntry({
    required this.id,
    required this.isRefund,
    required this.amount,
    required this.methodDisplay,
    required this.reference,
    required this.note,
    required this.paidAt,
    this.invoiceId,
    this.invoiceNumber,
    this.businessName,
    this.recordedBy,
  });
  final String id;
  final bool isRefund;
  final String amount;
  final String methodDisplay;
  final String reference;
  final String note;
  final DateTime? paidAt;
  final String? invoiceId, invoiceNumber, businessName, recordedBy;
  @override
  List<Object?> get props => [id, amount, isRefund];
}

class Invoice extends Equatable {
  const Invoice({
    required this.id,
    required this.number,
    required this.kind,
    required this.status,
    required this.businessId,
    required this.businessName,
    required this.ownerEmail,
    required this.planName,
    required this.billingCycle,
    required this.couponCode,
    required this.original,
    required this.discount,
    required this.total,
    required this.paid,
    required this.refunded,
    required this.netPaid,
    required this.balance,
    required this.symbol,
    required this.issuedAt,
    required this.dueDate,
    required this.isOverdue,
    required this.periodStart,
    required this.periodEnd,
    required this.voidReason,
    required this.payments,
  });

  final String id, number, kind;
  final InvoiceStatus status;
  final String businessId, businessName, ownerEmail;
  final String planName, billingCycle;
  final String? couponCode;
  final String original,
      discount,
      total,
      paid,
      refunded,
      netPaid,
      balance,
      symbol;
  final DateTime? issuedAt, periodStart, periodEnd;
  final String? dueDate;
  final bool isOverdue;
  final String voidReason;
  final List<PaymentEntry> payments;

  bool get isPlanRequest => kind == 'PLAN_REQUEST';

  @override
  List<Object?> get props => [
    id,
    status,
    paid,
    refunded,
    balance,
    payments.length,
  ];
}

class InvoiceFilter extends Equatable {
  const InvoiceFilter({
    this.statuses = const [],
    this.kind,
    this.overdue = false,
    this.search = '',
  });
  final List<InvoiceStatus> statuses;
  final String? kind;
  final bool overdue;
  final String search;

  InvoiceFilter copyWith({
    List<InvoiceStatus>? statuses,
    String? kind,
    bool clearKind = false,
    bool? overdue,
    String? search,
  }) => InvoiceFilter(
    statuses: statuses ?? this.statuses,
    kind: clearKind ? null : (kind ?? this.kind),
    overdue: overdue ?? this.overdue,
    search: search ?? this.search,
  );

  Map<String, dynamic> toQuery() => {
    if (statuses.isNotEmpty) 'status': statuses.map((s) => s.api).join(','),
    'kind': ?kind,
    if (overdue) 'overdue': 'true',
    if (search.isNotEmpty) 'search': search,
  };

  @override
  List<Object?> get props => [statuses, kind, overdue, search];
}
