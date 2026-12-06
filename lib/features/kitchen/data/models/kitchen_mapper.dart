import '../../../../core/network/paginated.dart';
import '../../domain/entities/kitchen_entities.dart';

class KitchenMapper {
  const KitchenMapper._();

  static List<KitchenAssignment> _assignments(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map<String, dynamic>>().map((a) {
      final staff = a['staff'] is Map ? a['staff'] as Map : const {};
      return KitchenAssignment(
        staffId: '${staff['id'] ?? ''}',
        staffName: '${staff['full_name'] ?? 'Staff'}',
        isActive: a['is_active'] != false && a['unassigned_at'] == null,
      );
    }).toList();
  }

  static KitchenItem item(JsonMap j) {
    final addons = (j['addons'] as List? ?? const [])
        .whereType<Map>()
        .map((a) => '${a['name']}')
        .toList();
    final mods = (j['modifiers'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (m) => m['group_name'] == null
              ? '${m['name']}'
              : '${m['group_name']}: ${m['name']}',
        )
        .toList();
    return KitchenItem(
      id: j['id'] as String,
      name: '${j['item_name'] ?? ''}',
      quantity: (j['quantity'] as num?)?.toInt() ?? 1,
      status: ItemStatus.from(j['status'] as String?),
      addons: addons,
      modifiers: mods,
      note: j['note'] as String?,
      assignments: _assignments(j['assignments']),
    );
  }

  static KitchenTicket ticket(JsonMap j) {
    final tables = (j['tables'] as List? ?? const [])
        .whereType<Map>()
        .map((t) => '${t['table_number']}')
        .toList();
    final waiter = j['waiter'];
    return KitchenTicket(
      id: j['id'] as String,
      ticketNumber: '${j['ticket_number'] ?? ''}',
      orderNumber: '${j['order_number'] ?? ''}',
      orderType: '${j['order_type'] ?? ''}',
      status: TicketStatus.from(j['status'] as String?),
      priority: TicketPriority.from(j['priority'] as String?),
      receivedAt:
          DateTime.tryParse(
            '${j['received_at'] ?? j['created_at']}',
          )?.toLocal() ??
          DateTime.now(),
      items: (j['items'] as List? ?? const [])
          .whereType<JsonMap>()
          .map(item)
          .toList(),
      tables: tables,
      guestCount: (j['guest_count'] as num?)?.toInt(),
      waiterName: waiter is Map ? waiter['full_name'] as String? : null,
      notes: j['notes'] as String?,
      assignments: _assignments(j['assignments']),
    );
  }

  static KitchenStats stats(JsonMap j) {
    int i(String k) => (j[k] as num?)?.toInt() ?? 0;
    return KitchenStats(
      newTickets: i('new_tickets'),
      accepted: i('accepted_tickets'),
      inProgress: i('in_progress_tickets'),
      ready: i('ready_tickets'),
      served: i('served_tickets'),
      cancelled: i('cancelled_tickets'),
      delayed: i('delayed_tickets'),
      avgPrepSeconds: i('average_prep_seconds'),
    );
  }
}
