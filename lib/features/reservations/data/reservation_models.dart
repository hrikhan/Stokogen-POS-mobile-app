import '../../../core/network/paginated.dart';
import '../domain/reservation_entities.dart';

/// JSON <-> entity mapping for reservations.
class ReservationModel {
  const ReservationModel._();

  static Reservation fromJson(JsonMap j) {
    final customer = j['customer'];
    String? name = j['guest_name'] as String?;
    String? phone = j['guest_phone'] as String?;
    String? customerId;
    if (customer is Map) {
      name = (customer['full_name'] as String?) ?? name;
      phone = (customer['phone'] as String?) ?? phone;
      customerId = customer['id'] as String?;
    }
    final branch = j['branch'];
    return Reservation(
      id: j['id'] as String,
      branchId:
          (branch is Map ? branch['id'] : j['branch_id']) as String? ?? '',
      date: (j['reservation_date'] ?? '') as String,
      time: (j['reservation_time'] ?? '00:00:00') as String,
      durationMinutes: (j['duration_minutes'] as num?)?.toInt() ?? 90,
      guests: (j['number_of_guests'] as num?)?.toInt() ?? 1,
      status: ReservationStatus.fromApi(j['status'] as String?),
      source: ReservationSource.fromApi(j['source'] as String?),
      customerId: customerId,
      customerName: name,
      customerPhone: phone,
      tables: [
        for (final t in (j['tables'] as List? ?? const []))
          if (t is Map)
            ReservedTable(
              id: t['id'] as String,
              number: '${t['table_number'] ?? ''}',
              capacity: (t['capacity'] as num?)?.toInt() ?? 0,
            ),
      ],
      note: (j['note'] ?? '') as String,
      orderId: j['order_id'] as String?,
    );
  }

  static JsonMap toJson(String branchId, ReservationDraft d) {
    final hasCustomer = d.customerId != null;
    return {
      'branch_id': branchId,
      if (hasCustomer) 'customer_id': d.customerId,
      if (!hasCustomer && d.guestName.trim().isNotEmpty)
        'guest_name': d.guestName.trim(),
      if (!hasCustomer && d.guestPhone.trim().isNotEmpty)
        'guest_phone': d.guestPhone.trim(),
      'table_ids': d.tableIds,
      'reservation_date': d.date,
      'reservation_time': d.time.length == 5 ? '${d.time}:00' : d.time,
      'duration_minutes': d.durationMinutes,
      'number_of_guests': d.guests,
      'status': d.status.api,
      'source': d.source.api,
      'note': d.note.trim(),
    };
  }

  static Availability availabilityFromJson(JsonMap j) => Availability(
    availableCapacity: (j['available_capacity'] as num?)?.toInt() ?? 0,
    enoughCapacity: j['enough_capacity'] != false,
    tables: [
      for (final t in (j['tables'] as List? ?? const []).cast<JsonMap>())
        AvailableTable(
          id: t['id'] as String,
          number: '${t['table_number'] ?? ''}',
          capacity: (t['capacity'] as num?)?.toInt() ?? 0,
          location: '${t['table_location'] ?? ''}',
          available: t['available'] != false,
          occupied: t['occupied'] == true,
          conflictCount: (t['conflicts'] as List?)?.length ?? 0,
        ),
    ],
  );
}
