import 'package:equatable/equatable.dart';

enum ReservationStatus {
  pending('Pending', 'PENDING'),
  confirmed('Confirmed', 'CONFIRMED'),
  completed('Seated', 'COMPLETED'),
  cancelled('Cancelled', 'CANCELLED'),
  noShow('No show', 'NO_SHOW');

  const ReservationStatus(this.label, this.api);
  final String label;
  final String api;

  static ReservationStatus fromApi(String? v) => values.firstWhere(
    (s) => s.api == v,
    orElse: () => ReservationStatus.pending,
  );

  /// Pending/confirmed are the only "live" states that can still change.
  bool get isActive =>
      this == ReservationStatus.pending || this == ReservationStatus.confirmed;
}

enum ReservationSource {
  phone('Phone', 'phone'),
  walkIn('Walk-in', 'walk_in'),
  web('Web', 'web'),
  app('App', 'app');

  const ReservationSource(this.label, this.api);
  final String label;
  final String api;

  static ReservationSource fromApi(String? v) => values.firstWhere(
    (s) => s.api == v,
    orElse: () => ReservationSource.phone,
  );
}

class ReservedTable extends Equatable {
  const ReservedTable({
    required this.id,
    required this.number,
    required this.capacity,
  });
  final String id;
  final String number;
  final int capacity;

  @override
  List<Object?> get props => [id, number, capacity];
}

class Reservation extends Equatable {
  const Reservation({
    required this.id,
    required this.branchId,
    required this.date,
    required this.time,
    required this.durationMinutes,
    required this.guests,
    required this.status,
    required this.source,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.tables = const [],
    this.note = '',
    this.orderId,
  });

  final String id;
  final String branchId;

  /// Branch-local `yyyy-MM-dd`.
  final String date;

  /// Branch-local `HH:mm:ss`.
  final String time;
  final int durationMinutes;
  final int guests;
  final ReservationStatus status;
  final ReservationSource source;
  final String? customerId;
  final String? customerName;
  final String? customerPhone;
  final List<ReservedTable> tables;
  final String note;
  final String? orderId;

  String get displayName =>
      (customerName?.trim().isNotEmpty ?? false) ? customerName! : 'Guest';

  /// `19:30` for display.
  String get shortTime => time.length >= 5 ? time.substring(0, 5) : time;

  /// End time `HH:mm` (can pass midnight; shown modulo 24h).
  String get endTime {
    final p = time.split(':');
    final start = (int.tryParse(p[0]) ?? 0) * 60 + (int.tryParse(p[1]) ?? 0);
    final end = (start + durationMinutes) % (24 * 60);
    return '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
  }

  int get totalCapacity => tables.fold(0, (a, t) => a + t.capacity);

  @override
  List<Object?> get props => [
    id,
    branchId,
    date,
    time,
    durationMinutes,
    guests,
    status,
    source,
    customerId,
    customerName,
    customerPhone,
    tables,
    note,
    orderId,
  ];
}

class ReservationDraft extends Equatable {
  const ReservationDraft({
    required this.date,
    required this.time,
    required this.guests,
    this.durationMinutes = 90,
    this.status = ReservationStatus.confirmed,
    this.source = ReservationSource.phone,
    this.customerId,
    this.guestName = '',
    this.guestPhone = '',
    this.tableIds = const [],
    this.note = '',
  });

  final String date;
  final String time;
  final int guests;
  final int durationMinutes;
  final ReservationStatus status;
  final ReservationSource source;
  final String? customerId;
  final String guestName;
  final String guestPhone;
  final List<String> tableIds;
  final String note;

  @override
  List<Object?> get props => [
    date,
    time,
    guests,
    durationMinutes,
    status,
    source,
    customerId,
    guestName,
    guestPhone,
    tableIds,
    note,
  ];
}

class AvailableTable extends Equatable {
  const AvailableTable({
    required this.id,
    required this.number,
    required this.capacity,
    required this.location,
    required this.available,
    required this.occupied,
    this.conflictCount = 0,
  });
  final String id;
  final String number;
  final int capacity;
  final String location;
  final bool available;
  final bool occupied;
  final int conflictCount;

  @override
  List<Object?> get props => [
    id,
    number,
    capacity,
    location,
    available,
    occupied,
    conflictCount,
  ];
}

class Availability extends Equatable {
  const Availability({
    required this.tables,
    required this.availableCapacity,
    required this.enoughCapacity,
  });
  final List<AvailableTable> tables;
  final int availableCapacity;
  final bool enoughCapacity;

  @override
  List<Object?> get props => [tables, availableCapacity, enoughCapacity];
}
