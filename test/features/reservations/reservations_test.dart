import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/realtime/realtime_service.dart';
import 'package:stokogen_mobile/features/reservations/data/reservation_models.dart';
import 'package:stokogen_mobile/features/reservations/domain/reservation_entities.dart';
import 'package:stokogen_mobile/features/reservations/domain/reservation_repository.dart';
import 'package:stokogen_mobile/features/reservations/domain/reservation_usecases.dart';
import 'package:stokogen_mobile/features/reservations/presentation/reservation_form_cubit.dart';
import 'package:stokogen_mobile/features/reservations/presentation/reservations_cubit.dart';

class _Repo extends Mock implements ReservationRepository {}

class _Rt extends Mock implements RealtimeService {}

const _json = {
  'id': 'r1',
  'branch': {'id': 'b1', 'name': 'Gulshan'},
  'customer': {'id': 'c1', 'full_name': 'Nadia Islam', 'phone': '01555555555'},
  'tables': [
    {'id': 't1', 'table_number': 'VIP-1', 'capacity': 8},
  ],
  'guest_name': null,
  'guest_phone': null,
  'reservation_date': '2026-10-23',
  'reservation_time': '19:30:00',
  'duration_minutes': 90,
  'number_of_guests': 6,
  'status': 'CONFIRMED',
  'source': 'phone',
  'note': 'Birthday',
  'order_id': null,
};

Reservation _res({
  String id = 'r1',
  ReservationStatus s = ReservationStatus.pending,
}) => Reservation(
  id: id,
  branchId: 'b1',
  date: '2026-10-23',
  time: '19:30:00',
  durationMinutes: 90,
  guests: 4,
  status: s,
  source: ReservationSource.phone,
);

void main() {
  late _Repo repo;
  late _Rt rt;

  setUpAll(() {
    registerFallbackValue(
      const ReservationDraft(date: '2026-10-23', time: '19:30', guests: 2),
    );
    registerFallbackValue(ReservationStatus.pending);
  });

  setUp(() {
    repo = _Repo();
    rt = _Rt();
    when(() => rt.events).thenAnswer((_) => const Stream.empty());
    when(() => rt.reconnected).thenAnswer((_) => const Stream.empty());
  });

  group('ReservationModel', () {
    test('parses an API reservation', () {
      final r = ReservationModel.fromJson(_json);
      expect(r.displayName, 'Nadia Islam');
      expect(r.status, ReservationStatus.confirmed);
      expect(r.shortTime, '19:30');
      expect(r.endTime, '21:00');
      expect(r.totalCapacity, 8);
      expect(r.tables.single.number, 'VIP-1');
    });

    test('serialises a guest draft without customer_id', () {
      final j = ReservationModel.toJson(
        'b1',
        const ReservationDraft(
          date: '2026-10-23',
          time: '19:30',
          guests: 2,
          guestName: ' Rafi ',
          guestPhone: '017',
        ),
      );
      expect(j.containsKey('customer_id'), isFalse);
      expect(j['guest_name'], 'Rafi');
      expect(j['reservation_time'], '19:30:00');
      expect(j['status'], 'CONFIRMED');
    });

    test('end time wraps past midnight', () {
      final r = Reservation(
        id: 'x',
        branchId: 'b',
        date: 'd',
        time: '23:30:00',
        durationMinutes: 90,
        guests: 1,
        status: ReservationStatus.pending,
        source: ReservationSource.web,
      );
      expect(r.endTime, '01:00');
    });
  });

  ReservationsCubit build() => ReservationsCubit(
    branchId: 'b1',
    getForDate: GetReservationsForDate(repo),
    setStatus: SetReservationStatus(repo),
    markNoShow: MarkReservationNoShow(repo),
    delete: DeleteReservation(repo),
    realtime: rt,
    today: DateTime(2026, 10, 23),
  );

  group('ReservationsCubit', () {
    blocTest<ReservationsCubit, ReservationsState>(
      'load -> ready with items',
      build: () {
        when(
          () => repo.getForDate('b1', '2026-10-23'),
        ).thenAnswer((_) async => Right([_res()]));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) {
        expect(c.state.status, ReservationsStatus.ready);
        expect(c.state.items.length, 1);
      },
    );

    blocTest<ReservationsCubit, ReservationsState>(
      'load failure with no data -> error',
      build: () {
        when(
          () => repo.getForDate(any(), any()),
        ).thenAnswer((_) async => const Left(NetworkFailure()));
        return build();
      },
      act: (c) => c.load(),
      verify: (c) => expect(c.state.status, ReservationsStatus.error),
    );

    blocTest<ReservationsCubit, ReservationsState>(
      'confirm replaces the item and toasts',
      build: () {
        when(
          () => repo.getForDate(any(), any()),
        ).thenAnswer((_) async => Right([_res()]));
        when(
          () => repo.setStatus('r1', ReservationStatus.confirmed),
        ).thenAnswer((_) async => Right(_res(s: ReservationStatus.confirmed)));
        return build();
      },
      act: (c) async {
        await c.load();
        await c.confirm(c.state.items.first);
      },
      verify: (c) {
        expect(c.state.items.first.status, ReservationStatus.confirmed);
        expect(c.state.toast, 'Reservation confirmed');
        expect(c.state.busyIds, isEmpty);
      },
    );

    blocTest<ReservationsCubit, ReservationsState>(
      'API conflict message is surfaced as an error toast',
      build: () {
        when(
          () => repo.getForDate(any(), any()),
        ).thenAnswer((_) async => Right([_res()]));
        when(() => repo.markNoShow('r1')).thenAnswer(
          (_) async =>
              const Left(ValidationFailure('Reservation has not started yet.')),
        );
        return build();
      },
      act: (c) async {
        await c.load();
        await c.noShow(c.state.items.first);
      },
      verify: (c) {
        expect(c.state.toast, 'Reservation has not started yet.');
        expect(c.state.toastIsError, isTrue);
      },
    );

    blocTest<ReservationsCubit, ReservationsState>(
      'filter and search narrow the list',
      build: () {
        when(() => repo.getForDate(any(), any())).thenAnswer(
          (_) async =>
              Right([_res(), _res(id: 'r2', s: ReservationStatus.cancelled)]),
        );
        return build();
      },
      act: (c) async {
        await c.load();
        c.setFilter(ReservationStatus.cancelled);
      },
      verify: (c) {
        expect(c.state.visible.single.id, 'r2');
        expect(c.state.count(null), 2);
      },
    );

    test('realtime reservation event triggers a debounced refetch', () async {
      final ctrl = StreamController<RealtimeEvent>();
      when(() => rt.events).thenAnswer((_) => ctrl.stream);
      var calls = 0;
      when(() => repo.getForDate(any(), any())).thenAnswer((_) async {
        calls++;
        return const Right(<Reservation>[]);
      });
      final c = build();
      ctrl.add(const RealtimeEvent(type: 'reservation.updated', data: {}));
      ctrl.add(const RealtimeEvent(type: 'reservation.created', data: {}));
      ctrl.add(const RealtimeEvent(type: 'order.updated', data: {}));
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(calls, 1);
      await c.close();
      await ctrl.close();
    });
  });

  group('ReservationFormCubit', () {
    ReservationFormCubit form() => ReservationFormCubit(
      branchId: 'b1',
      save: SaveReservation(repo),
      checkAvailability: CheckAvailability(repo),
      initial: const ReservationDraft(
        date: '2026-10-23',
        time: '19:30',
        guests: 4,
      ),
    );

    const avail = Availability(
      availableCapacity: 6,
      enoughCapacity: true,
      tables: [
        AvailableTable(
          id: 't1',
          number: 'T1',
          capacity: 2,
          location: 'Indoor',
          available: true,
          occupied: false,
        ),
        AvailableTable(
          id: 't2',
          number: 'T2',
          capacity: 4,
          location: 'Indoor',
          available: true,
          occupied: false,
        ),
      ],
    );

    blocTest<ReservationFormCubit, ReservationFormState>(
      'submit without customer or guest name is rejected locally',
      build: form,
      act: (c) => c.submit(),
      verify: (c) {
        expect(c.state.error, isNotNull);
        verifyNever(() => repo.create(any(), any()));
      },
    );

    blocTest<ReservationFormCubit, ReservationFormState>(
      'picked tables that cannot seat the guests are rejected locally',
      build: () {
        when(
          () => repo.availability(
            branchId: any(named: 'branchId'),
            date: any(named: 'date'),
            time: any(named: 'time'),
            durationMinutes: any(named: 'durationMinutes'),
            guests: any(named: 'guests'),
          ),
        ).thenAnswer((_) async => const Right(avail));
        return form();
      },
      act: (c) async {
        c.init();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        c.setGuestName('Rafi');
        c.toggleTable('t1');
        await c.submit();
      },
      verify: (c) {
        expect(c.state.error, contains('seat 2'));
        verifyNever(() => repo.create(any(), any()));
      },
    );

    blocTest<ReservationFormCubit, ReservationFormState>(
      'valid submit creates the reservation',
      build: () {
        when(
          () => repo.create('b1', any()),
        ).thenAnswer((_) async => Right(_res()));
        return form();
      },
      act: (c) async {
        c.setGuestName('Rafi');
        await c.submit();
      },
      verify: (c) {
        expect(c.state.saved?.id, 'r1');
        expect(c.state.saving, isFalse);
      },
    );

    blocTest<ReservationFormCubit, ReservationFormState>(
      'overlap error from the API is shown, not swallowed',
      build: () {
        when(() => repo.create('b1', any())).thenAnswer(
          (_) async => const Left(
            ValidationFailure('Table T1 is already reserved for that time.'),
          ),
        );
        return form();
      },
      act: (c) async {
        c.setGuestName('Rafi');
        await c.submit();
      },
      verify: (c) {
        expect(c.state.error, 'Table T1 is already reserved for that time.');
        expect(c.state.saved, isNull);
      },
    );

    blocTest<ReservationFormCubit, ReservationFormState>(
      'changing the time re-checks availability (debounced)',
      build: () {
        when(
          () => repo.availability(
            branchId: any(named: 'branchId'),
            date: any(named: 'date'),
            time: any(named: 'time'),
            durationMinutes: any(named: 'durationMinutes'),
            guests: any(named: 'guests'),
          ),
        ).thenAnswer((_) async => const Right(avail));
        return form();
      },
      act: (c) async {
        c.setTime('20:00');
        c.setTime('20:30');
        await Future<void>.delayed(const Duration(milliseconds: 700));
      },
      verify: (c) {
        verify(
          () => repo.availability(
            branchId: 'b1',
            date: '2026-10-23',
            time: '20:30',
            durationMinutes: 90,
            guests: 4,
          ),
        ).called(1);
        expect(c.state.availability, avail);
      },
    );
  });
}
