import 'package:equatable/equatable.dart';

enum TableStatus {
  available('Available'),
  occupied('Occupied'),
  reserved('Reserved');

  const TableStatus(this.label);
  final String label;

  static TableStatus fromApi(String? v) => switch (v) {
    'OCCUPIED' => occupied,
    'RESERVED' => reserved,
    _ => available,
  };

  String get api => name.toUpperCase();
}

enum TableLocation {
  indoor('Indoor', 'Indoor'),
  outdoor('Outdoor', 'outdoor'),
  vip('VIP', 'VIP');

  const TableLocation(this.label, this.api);
  final String label;

  /// Exact value the API accepts.
  final String api;

  static TableLocation fromApi(String? v) => switch ((v ?? '').toLowerCase()) {
    'outdoor' => outdoor,
    'vip' => vip,
    _ => indoor,
  };
}

class DiningTable extends Equatable {
  const DiningTable({
    required this.id,
    required this.number,
    required this.capacity,
    required this.status,
    required this.location,
    required this.branchId,
  });

  final String id;
  final String number;
  final int capacity;
  final TableStatus status;
  final TableLocation location;
  final String branchId;

  @override
  List<Object?> get props => [id, number, capacity, status, location, branchId];
}

class TableDraft extends Equatable {
  const TableDraft({
    required this.number,
    required this.capacity,
    required this.location,
  });
  final String number;
  final int capacity;
  final TableLocation location;

  @override
  List<Object?> get props => [number, capacity, location];
}
