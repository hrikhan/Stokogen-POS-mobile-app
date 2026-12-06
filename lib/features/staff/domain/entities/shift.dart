import 'package:equatable/equatable.dart';

class Shift extends Equatable {
  const Shift({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.breakMinutes,
    required this.scheduledMinutes,
    this.staffRole,
    this.branchId,
    this.note,
  });

  final String id;
  final String staffId;
  final String staffName;
  final String? staffRole;
  final String? branchId;

  /// Branch-local date `yyyy-MM-dd`.
  final String date;

  /// Branch-local `HH:mm`.
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final int scheduledMinutes;
  final String? note;

  /// An end before the start means the shift ends the next day.
  bool get endsNextDay => endTime.compareTo(startTime) < 0;

  @override
  List<Object?> get props => [
    id,
    staffId,
    staffName,
    staffRole,
    branchId,
    date,
    startTime,
    endTime,
    breakMinutes,
    scheduledMinutes,
    note,
  ];
}

class ShiftInput extends Equatable {
  const ShiftInput({
    this.id,
    required this.staffId,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.breakMinutes = 0,
    this.branchId,
    this.note,
  });

  final String? id;
  final String staffId;
  final String? branchId;
  final String date;
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final String? note;

  @override
  List<Object?> get props => [
    id,
    staffId,
    branchId,
    date,
    startTime,
    endTime,
    breakMinutes,
    note,
  ];
}

class BulkShiftInput extends Equatable {
  const BulkShiftInput({
    required this.staffIds,
    required this.dates,
    required this.startTime,
    required this.endTime,
    this.breakMinutes = 0,
    this.branchId,
  });

  final List<String> staffIds;
  final List<String> dates;
  final String startTime;
  final String endTime;
  final int breakMinutes;
  final String? branchId;

  @override
  List<Object?> get props => [
    staffIds,
    dates,
    startTime,
    endTime,
    breakMinutes,
    branchId,
  ];
}
