import 'package:equatable/equatable.dart';

/// Money is kept as the API's decimal string ("350.00"); never a float.
class MonthlyPoint extends Equatable {
  const MonthlyPoint({
    required this.month,
    required this.gross,
    required this.refunds,
    required this.net,
  });
  final String month; // yyyy-MM
  final String gross;
  final String refunds;
  final String net;
  @override
  List<Object?> get props => [month, gross, refunds, net];
}

class LabelledAmount extends Equatable {
  const LabelledAmount(this.label, this.net);
  final String label;
  final String net;
  @override
  List<Object?> get props => [label, net];
}

class Renewal extends Equatable {
  const Renewal({
    required this.businessId,
    required this.businessName,
    required this.planName,
    required this.billingCycle,
    required this.endDate,
    required this.expectedAmount,
  });
  final String businessId;
  final String businessName;
  final String planName;
  final String billingCycle;
  final DateTime? endDate;
  final String expectedAmount;
  @override
  List<Object?> get props => [businessId, endDate];
}

class RevenueSummary extends Equatable {
  const RevenueSummary({
    required this.currencySymbol,
    required this.dateFrom,
    required this.dateTo,
    required this.gross,
    required this.refunds,
    required this.net,
    required this.paymentsCount,
    required this.previousNet,
    required this.growthPercent,
    required this.allTimeNet,
    required this.mrr,
    required this.arr,
    required this.payingBusinesses,
    required this.arpa,
    required this.outstandingAmount,
    required this.outstandingInvoices,
    required this.overdueAmount,
    required this.overdueInvoices,
    required this.renewalCount,
    required this.renewalExpected,
    required this.renewals,
    required this.byPlan,
    required this.byMethod,
    required this.monthly,
  });

  final String currencySymbol;
  final String dateFrom;
  final String dateTo;
  final String gross;
  final String refunds;
  final String net;
  final int paymentsCount;
  final String previousNet;
  final double? growthPercent;
  final String allTimeNet;
  final String mrr;
  final String arr;
  final int payingBusinesses;
  final String arpa;
  final String outstandingAmount;
  final int outstandingInvoices;
  final String overdueAmount;
  final int overdueInvoices;
  final int renewalCount;
  final String renewalExpected;
  final List<Renewal> renewals;
  final List<LabelledAmount> byPlan;
  final List<LabelledAmount> byMethod;
  final List<MonthlyPoint> monthly;

  @override
  List<Object?> get props => [
    dateFrom,
    dateTo,
    net,
    gross,
    refunds,
    mrr,
    monthly,
  ];
}
