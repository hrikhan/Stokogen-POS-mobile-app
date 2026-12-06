import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/realtime/realtime_service.dart';
import '../domain/table_entities.dart';
import '../domain/table_usecases.dart';

enum TablesStatus { loading, ready, error }

class TablesState extends Equatable {
  const TablesState({
    this.status = TablesStatus.loading,
    this.tables = const [],
    this.filter,
    this.refreshing = false,
    this.busyIds = const {},
    this.error,
    this.toast,
  });

  final TablesStatus status;
  final List<DiningTable> tables;
  final TableLocation? filter;
  final bool refreshing;
  final Set<String> busyIds;
  final String? error;
  final String? toast;

  List<DiningTable> get visible => filter == null
      ? tables
      : tables.where((t) => t.location == filter).toList();
  int count(TableStatus s) => visible.where((t) => t.status == s).length;

  TablesState copyWith({
    TablesStatus? status,
    List<DiningTable>? tables,
    TableLocation? filter,
    bool clearFilter = false,
    bool? refreshing,
    Set<String>? busyIds,
    String? error,
    String? toast,
  }) => TablesState(
    status: status ?? this.status,
    tables: tables ?? this.tables,
    filter: clearFilter ? null : (filter ?? this.filter),
    refreshing: refreshing ?? this.refreshing,
    busyIds: busyIds ?? this.busyIds,
    error: error,
    toast: toast,
  );

  @override
  List<Object?> get props => [
    status,
    tables,
    filter,
    refreshing,
    busyIds,
    error,
    toast,
  ];
}

/// Floor view state. Refetches (debounced) when orders/reservations change
/// and after every WebSocket (re)connect.
class TablesCubit extends Cubit<TablesState> {
  TablesCubit({
    required this.branchId,
    required GetTables getTables,
    required ReleaseTable releaseTable,
    required DeleteTable deleteTable,
    required RealtimeService realtime,
  }) : _getTables = getTables,
       _release = releaseTable,
       _delete = deleteTable,
       super(const TablesState()) {
    _subs = [
      realtime.events
          .where((e) => e.of('order') || e.of('reservation'))
          .listen((_) => _scheduleRefetch()),
      realtime.reconnected.listen((_) => _scheduleRefetch()),
    ];
  }

  final String branchId;
  final GetTables _getTables;
  final ReleaseTable _release;
  final DeleteTable _delete;
  late final List<StreamSubscription<dynamic>> _subs;
  Timer? _debounce;

  void _scheduleRefetch() {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => load(silent: true),
    );
  }

  Future<void> load({bool silent = false}) async {
    if (isClosed) return;
    final hasData = state.status == TablesStatus.ready;
    if (!silent || !hasData) {
      emit(
        hasData
            ? state.copyWith(refreshing: true)
            : state.copyWith(status: TablesStatus.loading),
      );
    }
    final r = await _getTables(branchId);
    if (isClosed) return;
    r.fold(
      (f) => emit(
        hasData
            ? state.copyWith(
                refreshing: false,
                toast: silent ? null : f.message,
              )
            : state.copyWith(status: TablesStatus.error, error: f.message),
      ),
      (list) => emit(
        state.copyWith(
          status: TablesStatus.ready,
          tables: list,
          refreshing: false,
        ),
      ),
    );
  }

  void setFilter(TableLocation? l) => emit(
    l == null ? state.copyWith(clearFilter: true) : state.copyWith(filter: l),
  );

  Future<void> release(DiningTable t) async {
    emit(state.copyWith(busyIds: {...state.busyIds, t.id}));
    final r = await _release(t.id);
    final ids = {...state.busyIds}..remove(t.id);
    await r.fold(
      (f) async => emit(state.copyWith(busyIds: ids, toast: f.message)),
      (_) async {
        emit(state.copyWith(busyIds: ids, toast: '${t.number} released'));
        await load(silent: true);
      },
    );
  }

  Future<void> delete(DiningTable t) async {
    final r = await _delete(t.id);
    await r.fold((f) async => emit(state.copyWith(toast: f.message)), (
      _,
    ) async {
      emit(state.copyWith(toast: '${t.number} deleted'));
      await load(silent: true);
    });
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
