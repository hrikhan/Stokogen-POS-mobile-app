import 'package:equatable/equatable.dart';

class BusinessCounts extends Equatable {
  const BusinessCounts({
    required this.total,
    required this.activePaid,
    required this.trial,
    required this.grace,
    required this.expired,
    required this.suspended,
    required this.noSubscription,
  });
  final int total, activePaid, trial, grace, expired, suspended, noSubscription;
  @override
  List<Object?> get props => [
    total,
    activePaid,
    trial,
    grace,
    expired,
    suspended,
    noSubscription,
  ];
}

class PlanMix extends Equatable {
  const PlanMix(this.planName, this.cycle, this.paying, this.trial);
  final String planName;
  final String cycle;
  final int paying;
  final int trial;
  @override
  List<Object?> get props => [planName, cycle, paying, trial];
}

/// Row in an "at risk" list.
class RiskRow extends Equatable {
  const RiskRow({
    required this.businessId,
    required this.businessName,
    this.planName,
    this.date,
    this.note,
  });
  final String businessId;
  final String businessName;
  final String? planName;
  final DateTime? date;
  final String? note;
  @override
  List<Object?> get props => [businessId, businessName, planName, date, note];
}

class UpsellRow extends Equatable {
  const UpsellRow({
    required this.businessId,
    required this.businessName,
    required this.planName,
    required this.limits,
  });
  final String businessId;
  final String businessName;
  final String planName;
  final List<String> limits; // "Branches 2/2"
  @override
  List<Object?> get props => [businessId, limits];
}

class OverviewSummary extends Equatable {
  const OverviewSummary({
    required this.dateFrom,
    required this.dateTo,
    required this.counts,
    required this.signupsInPeriod,
    required this.signupsMonthly,
    required this.trialsStarted,
    required this.trialsConverted,
    required this.trialsRunning,
    required this.trialConversionRate,
    required this.payingAtStart,
    required this.churned,
    required this.churnedMrr,
    required this.churnRate,
    required this.moveNew,
    required this.moveRenewals,
    required this.moveUpgrades,
    required this.moveDowngrades,
    required this.moveSwitches,
    required this.expansionMrr,
    required this.contractionMrr,
    required this.planMix,
    required this.expiringSoon,
    required this.inGrace,
    required this.inactive,
    required this.inactiveDays,
    required this.upsell,
  });

  final String dateFrom, dateTo;
  final BusinessCounts counts;
  final int signupsInPeriod;
  final List<MapEntry<String, int>> signupsMonthly;
  final int trialsStarted, trialsConverted, trialsRunning;
  final double? trialConversionRate;
  final int payingAtStart, churned;
  final String churnedMrr;
  final double? churnRate;
  final int moveNew, moveRenewals, moveUpgrades, moveDowngrades, moveSwitches;
  final String expansionMrr, contractionMrr;
  final List<PlanMix> planMix;
  final List<RiskRow> expiringSoon, inGrace, inactive;
  final int inactiveDays;
  final List<UpsellRow> upsell;

  @override
  List<Object?> get props => [
    dateFrom,
    dateTo,
    counts,
    signupsInPeriod,
    churned,
    planMix,
  ];
}
