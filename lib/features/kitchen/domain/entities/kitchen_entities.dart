import 'package:equatable/equatable.dart';

enum TicketStatus {
  newTicket('NEW', 'New'),
  accepted('ACCEPTED', 'Accepted'),
  inProgress('IN_PROGRESS', 'In progress'),
  ready('READY', 'Ready'),
  served('SERVED', 'Served'),
  cancelled('CANCELLED', 'Cancelled');

  const TicketStatus(this.api, this.label);
  final String api;
  final String label;

  static TicketStatus from(String? v) => TicketStatus.values.firstWhere(
    (s) => s.api == v,
    orElse: () => TicketStatus.newTicket,
  );

  bool get isActive => this != served && this != cancelled;
}

enum ItemStatus {
  pending('PENDING', 'Pending'),
  preparing('PREPARING', 'Preparing'),
  ready('READY', 'Ready'),
  served('SERVED', 'Served'),
  cancelled('CANCELLED', 'Cancelled');

  const ItemStatus(this.api, this.label);
  final String api;
  final String label;

  static ItemStatus from(String? v) => ItemStatus.values.firstWhere(
    (s) => s.api == v,
    orElse: () => ItemStatus.pending,
  );
}

enum TicketPriority {
  low('LOW', 'Low'),
  normal('NORMAL', 'Normal'),
  high('HIGH', 'High'),
  urgent('URGENT', 'Urgent');

  const TicketPriority(this.api, this.label);
  final String api;
  final String label;

  static TicketPriority from(String? v) => TicketPriority.values.firstWhere(
    (s) => s.api == v,
    orElse: () => TicketPriority.normal,
  );
}

class KitchenAssignment extends Equatable {
  const KitchenAssignment({
    required this.staffId,
    required this.staffName,
    required this.isActive,
  });
  final String staffId;
  final String staffName;
  final bool isActive;

  @override
  List<Object?> get props => [staffId, staffName, isActive];
}

class KitchenItem extends Equatable {
  const KitchenItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.status,
    this.addons = const [],
    this.modifiers = const [],
    this.note,
    this.assignments = const [],
  });

  final String id;
  final String name;
  final int quantity;
  final ItemStatus status;
  final List<String> addons;

  /// e.g. "Spice level: Hot".
  final List<String> modifiers;
  final String? note;
  final List<KitchenAssignment> assignments;

  @override
  List<Object?> get props => [
    id,
    name,
    quantity,
    status,
    addons,
    modifiers,
    note,
    assignments,
  ];
}

class KitchenTicket extends Equatable {
  const KitchenTicket({
    required this.id,
    required this.ticketNumber,
    required this.orderNumber,
    required this.orderType,
    required this.status,
    required this.priority,
    required this.receivedAt,
    required this.items,
    this.tables = const [],
    this.guestCount,
    this.waiterName,
    this.notes,
    this.assignments = const [],
  });

  final String id;
  final String ticketNumber;
  final String orderNumber;
  final String orderType;
  final TicketStatus status;
  final TicketPriority priority;
  final DateTime receivedAt;
  final List<KitchenItem> items;
  final List<String> tables;
  final int? guestCount;
  final String? waiterName;
  final String? notes;
  final List<KitchenAssignment> assignments;

  List<KitchenAssignment> get activeAssignments =>
      assignments.where((a) => a.isActive).toList();

  @override
  List<Object?> get props => [
    id,
    ticketNumber,
    orderNumber,
    orderType,
    status,
    priority,
    receivedAt,
    items,
    tables,
    guestCount,
    waiterName,
    notes,
    assignments,
  ];
}

class KitchenStats extends Equatable {
  const KitchenStats({
    required this.newTickets,
    required this.accepted,
    required this.inProgress,
    required this.ready,
    required this.served,
    required this.cancelled,
    required this.delayed,
    required this.avgPrepSeconds,
  });

  final int newTickets;
  final int accepted;
  final int inProgress;
  final int ready;
  final int served;
  final int cancelled;
  final int delayed;
  final int avgPrepSeconds;

  @override
  List<Object?> get props => [
    newTickets,
    accepted,
    inProgress,
    ready,
    served,
    cancelled,
    delayed,
    avgPrepSeconds,
  ];
}

/// Ticket-level action buttons.
enum TicketAction { accept, start, markReady, markServed, cancel }

enum ItemAction { start, markReady, markServed, cancel }
