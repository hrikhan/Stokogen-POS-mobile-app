import 'package:dio/dio.dart';

import '../../../../core/network/paginated.dart';
import '../../domain/entities/kitchen_entities.dart';
import '../models/kitchen_mapper.dart';

class KitchenRemoteDataSource {
  const KitchenRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<KitchenTicket>> tickets(String branchId) async {
    final p = await getPage(
      _dio,
      '/api/kitchen-tickets/',
      pageSize: 100,
      query: {'branch_id': branchId, 'ordering': '-received_at'},
      fromJson: KitchenMapper.ticket,
    );
    return p.items;
  }

  Future<KitchenStats> stats(String branchId) async {
    final res = await _dio.get<dynamic>(
      '/api/kitchen-dashboard/',
      queryParameters: {'branch_id': branchId},
    );
    return KitchenMapper.stats(unwrapObject(res));
  }

  static const _ticketPath = {
    TicketAction.accept: 'accept',
    TicketAction.start: 'start',
    TicketAction.markReady: 'mark-ready',
    TicketAction.markServed: 'mark-served',
    TicketAction.cancel: 'cancel',
  };

  static const _itemPath = {
    ItemAction.start: 'start',
    ItemAction.markReady: 'mark-ready',
    ItemAction.markServed: 'mark-served',
    ItemAction.cancel: 'cancel',
  };

  Map<String, dynamic> _note(String? n) => {
    if (n != null && n.trim().isNotEmpty) 'note': n.trim(),
  };

  Future<KitchenTicket> ticketAction(
    String id,
    TicketAction a,
    String? note,
  ) async {
    final res = await _dio.post<dynamic>(
      '/api/kitchen-tickets/$id/${_ticketPath[a]}/',
      data: _note(note),
    );
    return KitchenMapper.ticket(unwrapObject(res));
  }

  Future<void> itemAction(String id, ItemAction a, String? note) =>
      _dio.post<dynamic>(
        '/api/kitchen-ticket-items/$id/${_itemPath[a]}/',
        data: _note(note),
      );

  Future<KitchenTicket> getTicket(String id) async {
    final res = await _dio.get<dynamic>('/api/kitchen-tickets/$id/');
    return KitchenMapper.ticket(unwrapObject(res));
  }

  Future<KitchenTicket> setPriority(String id, TicketPriority p) async {
    final res = await _dio.patch<dynamic>(
      '/api/kitchen-tickets/$id/',
      data: {'priority': p.api},
    );
    return KitchenMapper.ticket(unwrapObject(res));
  }

  Future<KitchenTicket> assign(
    String id,
    String staffId, {
    required bool assign,
  }) async {
    final res = await _dio.post<dynamic>(
      '/api/kitchen-tickets/$id/${assign ? 'assign-staff' : 'unassign-staff'}/',
      data: {'staff_id': staffId},
    );
    return KitchenMapper.ticket(unwrapObject(res));
  }
}
