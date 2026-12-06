import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stokogen_mobile/core/error/failures.dart';
import 'package:stokogen_mobile/core/realtime/realtime_service.dart';
import 'package:stokogen_mobile/features/tables/data/table_remote_data_source.dart';
import 'package:stokogen_mobile/features/tables/data/table_repository_impl.dart';
import 'package:stokogen_mobile/features/tables/domain/table_entities.dart';
import 'package:stokogen_mobile/features/tables/domain/table_repository.dart';
import 'package:stokogen_mobile/features/tables/domain/table_usecases.dart';
import 'package:stokogen_mobile/features/tables/presentation/tables_cubit.dart';

class _Repo extends Mock implements TableRepository {}

class _Remote extends Mock implements TableRemoteDataSource {}

class _Rt extends Mock implements RealtimeService {}

const _t1 = DiningTable(
  id: 't1',
  number: 'T1',
  capacity: 4,
  status: TableStatus.occupied,
  location: TableLocation.indoor,
  branchId: 'b',
);
const _t2 = DiningTable(
  id: 't2',
  number: 'T2',
  capacity: 2,
  status: TableStatus.available,
  location: TableLocation.vip,
  branchId: 'b',
);

void main() {
  test('parses API enums', () {
    expect(TableStatus.fromApi('RESERVED'), TableStatus.reserved);
    expect(TableLocation.fromApi('outdoor'), TableLocation.outdoor);
    expect(TableLocation.fromApi('VIP'), TableLocation.vip);
    expect(TableLocation.outdoor.api, 'outdoor');
  });

  test('TableRemoteDataSource.fromJson', () {
    final t = TableRemoteDataSource.fromJson({
      'id': 'x',
      'table_number': 'T-9',
      'capacity': 6,
      'status': 'OCCUPIED',
      'table_location': 'Indoor',
      'branch': {'id': 'br'},
    });
    expect(
      (t.number, t.capacity, t.status, t.branchId),
      ('T-9', 6, TableStatus.occupied, 'br'),
    );
  });

  group('release (repository)', () {
    test('no order found -> NotFoundFailure', () async {
      final remote = _Remote();
      when(() => remote.latestOrderId('t1')).thenAnswer((_) async => null);
      final r = await TableRepositoryImpl(remote).releaseTable('t1');
      expect(r.fold((f) => f, (_) => null), isA<NotFoundFailure>());
    });

    test('finds latest order then releases it', () async {
      final remote = _Remote();
      when(() => remote.latestOrderId('t1')).thenAnswer((_) async => 'o1');
      when(() => remote.releaseOrderTables('o1')).thenAnswer((_) async {});
      final r = await TableRepositoryImpl(remote).releaseTable('t1');
      expect(r.isRight(), isTrue);
      verify(() => remote.releaseOrderTables('o1')).called(1);
    });

    test('kitchen-not-served 400 surfaces the server message', () async {
      final remote = _Remote();
      when(() => remote.latestOrderId('t1')).thenAnswer((_) async => 'o1');
      when(() => remote.releaseOrderTables('o1')).thenThrow(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(),
            statusCode: 400,
            data: {
              'detail':
                  'Kitchen ticket is Ready. Tables can be released after it is served.',
            },
          ),
        ),
      );
      final r = await TableRepositoryImpl(remote).releaseTable('t1');
      expect(
        r.fold((f) => f.message, (_) => ''),
        contains('after it is served'),
      );
    });
  });

  group('TablesCubit', () {
    late _Repo repo;
    late _Rt rt;
    late StreamController<RealtimeEvent> events;
    late StreamController<void> reconnected;

    TablesCubit build() => TablesCubit(
      branchId: 'b',
      getTables: GetTables(repo),
      releaseTable: ReleaseTable(repo),
      deleteTable: DeleteTable(repo),
      realtime: rt,
    );

    setUp(() {
      repo = _Repo();
      rt = _Rt();
      events = StreamController<RealtimeEvent>.broadcast();
      reconnected = StreamController<void>.broadcast();
      when(() => rt.events).thenAnswer((_) => events.stream);
      when(() => rt.reconnected).thenAnswer((_) => reconnected.stream);
      when(
        () => repo.getTables('b'),
      ).thenAnswer((_) async => const Right([_t1, _t2]));
    });

    test('load, location filter and counts', () async {
      final c = build();
      await c.load();
      expect(c.state.status, TablesStatus.ready);
      expect(c.state.count(TableStatus.occupied), 1);
      c.setFilter(TableLocation.vip);
      expect(c.state.visible, [_t2]);
      c.setFilter(null);
      expect(c.state.visible.length, 2);
      await c.close();
    });

    test('realtime order event triggers a debounced refetch', () async {
      final c = build();
      await c.load();
      clearInteractions(repo);
      events.add(const RealtimeEvent(type: 'order.updated', data: {}));
      events.add(const RealtimeEvent(type: 'order.created', data: {}));
      await Future<void>.delayed(const Duration(milliseconds: 700));
      verify(() => repo.getTables('b')).called(1);
      await c.close();
    });

    test('unrelated events are ignored; reconnect refetches', () async {
      final c = build();
      await c.load();
      clearInteractions(repo);
      events.add(const RealtimeEvent(type: 'kitchen_ticket.updated', data: {}));
      await Future<void>.delayed(const Duration(milliseconds: 600));
      verifyNever(() => repo.getTables('b'));
      reconnected.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      verify(() => repo.getTables('b')).called(1);
      await c.close();
    });

    test('release failure shows toast and keeps table', () async {
      when(() => repo.releaseTable('t1')).thenAnswer(
        (_) async => const Left(ValidationFailure('Ticket not served')),
      );
      final c = build();
      await c.load();
      await c.release(_t1);
      expect(c.state.toast, 'Ticket not served');
      expect(c.state.busyIds, isEmpty);
      await c.close();
    });

    test('release success refetches', () async {
      when(
        () => repo.releaseTable('t1'),
      ).thenAnswer((_) async => const Right(unit));
      final c = build();
      await c.load();
      clearInteractions(repo);
      final toasts = <String>[];
      final sub = c.stream.listen((s) {
        if (s.toast != null) toasts.add(s.toast!);
      });
      await c.release(_t1);
      await sub.cancel();
      verify(() => repo.getTables('b')).called(1);
      expect(toasts, ['T1 released']);
      await c.close();
    });
  });
}
