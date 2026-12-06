import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/error/failures.dart';
import '../../../core/realtime/realtime_service.dart';
import '../domain/reservation_entities.dart';
import '../domain/reservation_usecases.dart';

enum ReservationsStatus { loading, ready, error }

String apiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

class ReservationsState extends Equatable {
  const ReservationsState({
    required this.date,
    this.status = ReservationsStatus.loading,
    this.items = const [],
    this.filter,
    this.search = '',
    this.refreshing = false,
    this.busyIds = const {},
    this.error,
    this.toast,
    this.toastIsError = false,
  });

  final DateTime date;
  final ReservationsStatus status;
  final List<Reservation> items;
  final ReservationStatus? filter;
  final String search;
  final bool refreshing;
  final Set<String> busyIds;
  final String? error;
  final String? toast;
  final bool toastIsError;

  int count(ReservationStatus? s) =>
      s == null ? items.length : items.where((r) => r.status == s).length;

  List<Reservation> get visible {
    final q = search.trim().toLowerCase();
    return items.where((r) {
      if (filter != null && r.status != filter) return false;
      if (q.isEmpty) return true;
      return r.displayName.toLowerCase().contains(q) ||
          (r.customerPhone ?? '').contains(q) ||
          r.tables.any((t) => t.number.toLowerCase().contains(q));
    }).toList();
  }

  ReservationsState copyWith({
    DateTime? date,
    ReservationsStatus? status,
    List<Reservation>? items,
    ReservationStatus? filter,
    bool clearFilter = false,
    String? search,
    bool? refreshing,
    Set<String>? busyIds,
    String? error,
    String? toast,
    bool toastIsError = false,
  }) => ReservationsState(
    date: date ?? this.date,
    status: status ?? this.status,
    items: items ?? this.items,
    filter: clearFilter ? null : (filter ?? this.filter),
    search: search ?? this.search,
    refreshing: refreshing ?? this.refreshing,
    busyIds: busyIds ?? this.busyIds,
    error: error,
    toast: toast,
    toastIsError: toastIsError,
  );

  @override
  List<Object?> get props => [
    date,
    status,
    items,
    filter,
    search,
    refreshing,
    busyIds,
    error,
    toast,
    toastIsError,
  ];
}

/// Reservations of one branch for one day. Refetches (debounced 400ms) on
/// `reservation.*` events and after every realtime reconnect.
class ReservationsCubit extends Cubit<ReservationsState> {
  ReservationsCubit({
    required this.branchId,
    required GetReservationsForDate getForDate,
    required SetReservationStatus setStatus,
    required MarkReservationNoShow markNoShow,
    required DeleteReservation delete,
    required RealtimeService realtime,
    DateTime? today,
  }) : _get = getForDate,
       _setStatus = setStatus,
       _noShow = markNoShow,
       _delete = delete,
       super(ReservationsState(date: _dateOnly(today ?? DateTime.now()))) {
    _subs = [
      realtime.events
          .where((e) => e.of('reservation'))
          .listen((_) => _debounced()),
      realtime.reconnected.listen((_) => _debounced()),
    ];
  }

  final String branchId;
  final GetReservationsForDate _get;
  final SetReservationStatus _setStatus;
  final MarkReservationNoShow _noShow;
  final DeleteReservation _delete;
  late final List<StreamSubscription<dynamic>> _subs;
  Timer? _debounce;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  void _debounced() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!isClosed) refresh(silent: true);
    });
  }

  Future<void> load() async {
    emit(state.copyWith(status: ReservationsStatus.loading));
    await _fetch();
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) emit(state.copyWith(refreshing: true));
    await _fetch();
  }

  Future<void> _fetch() async {
    final r = await _get(branchId, apiDate(state.date));
    if (isClosed) return;
    r.fold(
      (f) => emit(
        state.copyWith(
          status: state.items.isEmpty
              ? ReservationsStatus.error
              : ReservationsStatus.ready,
          error: f.message,
          refreshing: false,
        ),
      ),
      (list) => emit(
        state.copyWith(
          status: ReservationsStatus.ready,
          items: list,
          refreshing: false,
        ),
      ),
    );
  }

  Future<void> setDate(DateTime d) async {
    final day = _dateOnly(d);
    if (day == state.date) return;
    emit(
      state.copyWith(
        date: day,
        status: ReservationsStatus.loading,
        items: const [],
      ),
    );
    await _fetch();
  }

  void setFilter(ReservationStatus? s) => emit(
    s == null ? state.copyWith(clearFilter: true) : state.copyWith(filter: s),
  );

  void setSearch(String q) => emit(state.copyWith(search: q));

  Future<void> confirm(Reservation r) => _act(
    r.id,
    () => _setStatus(r.id, ReservationStatus.confirmed),
    'Reservation confirmed',
  );

  Future<void> cancel(Reservation r) => _act(
    r.id,
    () => _setStatus(r.id, ReservationStatus.cancelled),
    'Reservation cancelled',
  );

  Future<void> noShow(Reservation r) =>
      _act(r.id, () => _noShow(r.id), 'Marked as no-show');

  Future<void> remove(Reservation r) async {
    _busy(r.id, true);
    final res = await _delete(r.id);
    if (isClosed) return;
    res.fold(
      (f) => emit(
        state.copyWith(
          busyIds: {...state.busyIds}..remove(r.id),
          toast: f.message,
          toastIsError: true,
        ),
      ),
      (_) => emit(
        state.copyWith(
          items: state.items.where((x) => x.id != r.id).toList(),
          busyIds: {...state.busyIds}..remove(r.id),
          toast: 'Reservation deleted',
        ),
      ),
    );
  }

  void _busy(String id, bool on) => emit(
    state.copyWith(
      busyIds: on ? {...state.busyIds, id} : ({...state.busyIds}..remove(id)),
    ),
  );

  Future<void> _act(
    String id,
    Future<Either<Failure, Reservation>> Function() call,
    String okMessage,
  ) async {
    _busy(id, true);
    final res = await call();
    if (isClosed) return;
    res.fold(
      (f) => emit(
        state.copyWith(
          busyIds: {...state.busyIds}..remove(id),
          toast: f.message,
          toastIsError: true,
        ),
      ),
      (updated) => emit(
        state.copyWith(
          items: [for (final x in state.items) x.id == id ? updated : x],
          busyIds: {...state.busyIds}..remove(id),
          toast: okMessage,
        ),
      ),
    );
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
