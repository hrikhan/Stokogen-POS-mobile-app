import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/realtime/realtime_service.dart';
import 'package:stokogen_mobile/features/kitchen/data/models/kitchen_mapper.dart';
import 'package:stokogen_mobile/features/kitchen/domain/entities/kitchen_entities.dart';
import 'package:stokogen_mobile/features/kitchen/domain/repositories/kitchen_repository.dart';
import 'package:stokogen_mobile/features/kitchen/domain/usecases/kitchen_usecases.dart';
import 'package:stokogen_mobile/features/kitchen/presentation/bloc/kitchen_bloc.dart';

class _Repo extends Mock implements KitchenRepository {}

class _Rt extends Mock implements RealtimeService {}

const _stats = KitchenStats(
  newTickets: 1,
  accepted: 0,
  inProgress: 0,
  ready: 0,
  served: 0,
  cancelled: 0,
  delayed: 0,
  avgPrepSeconds: 0,
);

KitchenTicket _ticket(String id, TicketStatus s) => KitchenTicket(
  id: id,
  ticketNumber: 'KIT-$id',
  orderNumber: 'ORD-$id',
  orderType: 'DINE_IN',
  status: s,
  priority: TicketPriority.normal,
  receivedAt: DateTime(2026),
  items: const [],
);

void main() {
  test('mapper parses ticket, items, addons, modifiers and tables', () {
    final t = KitchenMapper.ticket({
      'id': 't1',
      'order_number': 'ORD-1',
      'order_type': 'DINE_IN',
      'tables': [
        {'id': 'x', 'table_number': 'T4'},
      ],
      'guest_count': 2,
      'waiter': {'id': 'w', 'full_name': 'Karim'},
      'ticket_number': 'KIT-1',
      'status': 'IN_PROGRESS',
      'priority': 'URGENT',
      'received_at': '2026-10-21T22:46:39Z',
      'items': [
        {
          'id': 'i1',
          'item_name': 'Burger',
          'quantity': 2,
          'status': 'PREPARING',
          'addons': [
            {'id': 'a', 'name': 'Extra Cheese'},
          ],
          'modifiers': [
            {'id': 'm', 'group_name': 'Spice', 'name': 'Hot'},
          ],
          'note': 'Well done',
        },
      ],
      'assignments': [
        {
          'staff': {'id': 's1', 'full_name': 'Kamal'},
          'is_active': true,
          'unassigned_at': null,
        },
      ],
    });
    expect(t.status, TicketStatus.inProgress);
    expect(t.priority, TicketPriority.urgent);
    expect(t.tables, ['T4']);
    expect(t.waiterName, 'Karim');
    expect(t.items.single.modifiers, ['Spice: Hot']);
    expect(t.items.single.addons, ['Extra Cheese']);
    expect(t.activeAssignments.single.staffName, 'Kamal');
  });

  group('KitchenBloc', () {
    late _Repo repo;
    late _Rt rt;

    KitchenBloc build() => KitchenBloc(
      getTickets: GetKitchenTicketsUseCase(repo),
      getStats: GetKitchenStatsUseCase(repo),
      ticketAction: TicketActionUseCase(repo),
      itemAction: ItemActionUseCase(repo),
      setPriority: SetTicketPriorityUseCase(repo),
      assignStaff: AssignTicketStaffUseCase(repo),
      realtime: rt,
    );

    setUp(() {
      repo = _Repo();
      rt = _Rt();
      when(() => rt.events).thenAnswer((_) => const Stream.empty());
      when(() => rt.reconnected).thenAnswer((_) => const Stream.empty());
      when(
        () => repo.getStats(any()),
      ).thenAnswer((_) async => const Right(_stats));
    });

    blocTest<KitchenBloc, KitchenState>(
      'loads tickets',
      build: () {
        when(() => repo.getTickets('b')).thenAnswer(
          (_) async => Right([_ticket('1', TicketStatus.newTicket)]),
        );
        return build();
      },
      act: (b) => b.add(const KitchenStarted('b')),
      expect: () => [
        const KitchenState(),
        isA<KitchenState>()
            .having((s) => s.status, 'status', KitchenStatus.success)
            .having((s) => s.tickets.length, 'tickets', 1),
      ],
    );

    blocTest<KitchenBloc, KitchenState>(
      'empty branch -> empty state',
      build: () {
        when(
          () => repo.getTickets('b'),
        ).thenAnswer((_) async => const Right([]));
        return build();
      },
      act: (b) => b.add(const KitchenStarted('b')),
      expect: () => [
        const KitchenState(),
        isA<KitchenState>().having(
          (s) => s.status,
          'status',
          KitchenStatus.empty,
        ),
      ],
    );

    blocTest<KitchenBloc, KitchenState>(
      'load failure -> error state',
      build: () {
        when(
          () => repo.getTickets('b'),
        ).thenAnswer((_) async => const Left(NetworkFailure()));
        return build();
      },
      act: (b) => b.add(const KitchenStarted('b')),
      expect: () => [
        const KitchenState(),
        isA<KitchenState>().having(
          (s) => s.status,
          'status',
          KitchenStatus.error,
        ),
      ],
    );

    blocTest<KitchenBloc, KitchenState>(
      'accept replaces the ticket with the server response',
      build: () {
        var accepted = false;
        when(() => repo.getTickets('b')).thenAnswer(
          (_) async => Right([
            _ticket(
              '1',
              accepted ? TicketStatus.accepted : TicketStatus.newTicket,
            ),
          ]),
        );
        when(
          () => repo.ticketAction('1', TicketAction.accept, note: null),
        ).thenAnswer((_) async {
          accepted = true;
          return Right(_ticket('1', TicketStatus.accepted));
        });
        return build();
      },
      act: (b) async {
        b.add(const KitchenStarted('b'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        b.add(const KitchenTicketActed('1', TicketAction.accept));
      },
      wait: const Duration(milliseconds: 600),
      verify: (b) {
        expect(b.state.tickets.single.status, TicketStatus.accepted);
        expect(b.state.busyIds, isEmpty);
      },
    );

    blocTest<KitchenBloc, KitchenState>(
      'failed action surfaces message and keeps ticket',
      build: () {
        when(() => repo.getTickets('b')).thenAnswer(
          (_) async => Right([_ticket('1', TicketStatus.newTicket)]),
        );
        when(
          () => repo.ticketAction('1', TicketAction.accept, note: null),
        ).thenAnswer((_) async => const Left(ReadOnlyFailure()));
        return build();
      },
      act: (b) async {
        b.add(const KitchenStarted('b'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        b.add(const KitchenTicketActed('1', TicketAction.accept));
      },
      wait: const Duration(milliseconds: 600),
      verify: (b) {
        expect(b.state.tickets.single.status, TicketStatus.newTicket);
        expect(b.state.messageIsError, isTrue);
      },
    );

    test('live kitchen_ticket.created refetches and bumps alertSeq', () async {
      final events = StreamController<RealtimeEvent>.broadcast();
      when(() => rt.events).thenAnswer((_) => events.stream);
      var call = 0;
      when(() => repo.getTickets('b')).thenAnswer((_) async {
        call++;
        return Right(
          call == 1
              ? [_ticket('1', TicketStatus.newTicket)]
              : [
                  _ticket('2', TicketStatus.newTicket),
                  _ticket('1', TicketStatus.newTicket),
                ],
        );
      });
      final b = build()..add(const KitchenStarted('b'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      events.add(const RealtimeEvent(type: 'kitchen_ticket.created', data: {}));
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(b.state.tickets.length, 2);
      expect(b.state.alertSeq, 1);
      await b.close();
      await events.close();
    });
  });
}
