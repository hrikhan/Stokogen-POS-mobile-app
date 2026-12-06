import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/realtime/realtime_service.dart';
import '../../domain/entities/kitchen_entities.dart';
import '../../domain/usecases/kitchen_usecases.dart';

// ---------------- events ----------------
sealed class KitchenEvent extends Equatable {
  const KitchenEvent();
  @override
  List<Object?> get props => [];
}

class KitchenStarted extends KitchenEvent {
  const KitchenStarted(this.branchId);
  final String branchId;
  @override
  List<Object?> get props => [branchId];
}

class KitchenRefreshed extends KitchenEvent {
  const KitchenRefreshed({this.silent = true});
  final bool silent;
  @override
  List<Object?> get props => [silent];
}

class KitchenRealtime extends KitchenEvent {
  const KitchenRealtime({this.created = false});
  final bool created;
  @override
  List<Object?> get props => [created];
}

class KitchenTicketActed extends KitchenEvent {
  const KitchenTicketActed(this.ticketId, this.action, {this.note});
  final String ticketId;
  final TicketAction action;
  final String? note;
  @override
  List<Object?> get props => [ticketId, action, note];
}

class KitchenItemActed extends KitchenEvent {
  const KitchenItemActed(this.itemId, this.action, {this.note});
  final String itemId;
  final ItemAction action;
  final String? note;
  @override
  List<Object?> get props => [itemId, action, note];
}

class KitchenPriorityChanged extends KitchenEvent {
  const KitchenPriorityChanged(this.ticketId, this.priority);
  final String ticketId;
  final TicketPriority priority;
  @override
  List<Object?> get props => [ticketId, priority];
}

class KitchenAssignToggled extends KitchenEvent {
  const KitchenAssignToggled(
    this.ticketId,
    this.staffId, {
    required this.assign,
  });
  final String ticketId;
  final String staffId;
  final bool assign;
  @override
  List<Object?> get props => [ticketId, staffId, assign];
}

class KitchenMessageShown extends KitchenEvent {
  const KitchenMessageShown();
}

// ---------------- state ----------------
enum KitchenStatus { loading, success, empty, error }

class KitchenState extends Equatable {
  const KitchenState({
    this.status = KitchenStatus.loading,
    this.tickets = const [],
    this.stats,
    this.error,
    this.refreshing = false,
    this.busyIds = const {},
    this.message,
    this.messageIsError = false,
    this.alertSeq = 0,
  });

  final KitchenStatus status;
  final List<KitchenTicket> tickets;
  final KitchenStats? stats;
  final String? error;
  final bool refreshing;

  /// Ticket ids with a request in flight (their buttons are disabled).
  final Set<String> busyIds;
  final String? message;
  final bool messageIsError;

  /// Bumped when a new ticket arrives live; the page plays sound/haptic on change.
  final int alertSeq;

  List<KitchenTicket> byStatus(TicketStatus s) =>
      tickets.where((t) => t.status == s).toList();

  KitchenState copyWith({
    KitchenStatus? status,
    List<KitchenTicket>? tickets,
    KitchenStats? stats,
    String? error,
    bool? refreshing,
    Set<String>? busyIds,
    String? message,
    bool? messageIsError,
    bool clearMessage = false,
    int? alertSeq,
  }) => KitchenState(
    status: status ?? this.status,
    tickets: tickets ?? this.tickets,
    stats: stats ?? this.stats,
    error: error,
    refreshing: refreshing ?? this.refreshing,
    busyIds: busyIds ?? this.busyIds,
    message: clearMessage ? null : (message ?? this.message),
    messageIsError: clearMessage
        ? false
        : (messageIsError ?? (message != null ? false : this.messageIsError)),
    alertSeq: alertSeq ?? this.alertSeq,
  );

  @override
  List<Object?> get props => [
    status,
    tickets,
    stats,
    error,
    refreshing,
    busyIds,
    message,
    messageIsError,
    alertSeq,
  ];
}

// ---------------- bloc ----------------
class KitchenBloc extends Bloc<KitchenEvent, KitchenState> {
  KitchenBloc({
    required GetKitchenTicketsUseCase getTickets,
    required GetKitchenStatsUseCase getStats,
    required TicketActionUseCase ticketAction,
    required ItemActionUseCase itemAction,
    required SetTicketPriorityUseCase setPriority,
    required AssignTicketStaffUseCase assignStaff,
    required RealtimeService realtime,
  }) : _getTickets = getTickets,
       _getStats = getStats,
       _ticketAction = ticketAction,
       _itemAction = itemAction,
       _setPriority = setPriority,
       _assign = assignStaff,
       super(const KitchenState()) {
    on<KitchenStarted>(_onStarted);
    on<KitchenRefreshed>(_onRefreshed);
    on<KitchenRealtime>(_onRealtime);
    on<KitchenTicketActed>(_onTicketAction);
    on<KitchenItemActed>(_onItemAction);
    on<KitchenPriorityChanged>(_onPriority);
    on<KitchenAssignToggled>(_onAssign);
    on<KitchenMessageShown>(
      (e, emit) => emit(state.copyWith(clearMessage: true)),
    );

    _subs.add(
      realtime.events.where((e) => e.of('kitchen_ticket')).listen((e) {
        add(KitchenRealtime(created: e.type == 'kitchen_ticket.created'));
      }),
    );
    // Missed events are not replayed: refetch after every (re)connect.
    _subs.add(realtime.reconnected.listen((_) => add(const KitchenRealtime())));
  }

  final GetKitchenTicketsUseCase _getTickets;
  final GetKitchenStatsUseCase _getStats;
  final TicketActionUseCase _ticketAction;
  final ItemActionUseCase _itemAction;
  final SetTicketPriorityUseCase _setPriority;
  final AssignTicketStaffUseCase _assign;

  final List<StreamSubscription<dynamic>> _subs = [];
  String? _branchId;
  Timer? _debounce;
  bool _pendingCreated = false;

  Future<void> _onStarted(KitchenStarted e, Emitter<KitchenState> emit) async {
    _branchId = e.branchId;
    emit(const KitchenState());
    await _load(emit);
  }

  Future<void> _onRefreshed(
    KitchenRefreshed e,
    Emitter<KitchenState> emit,
  ) async {
    if (_branchId == null) return;
    if (e.silent) {
      emit(state.copyWith(refreshing: true));
    } else {
      emit(const KitchenState());
    }
    await _load(emit);
  }

  /// Debounce 400ms: one action can send several events.
  Future<void> _onRealtime(
    KitchenRealtime e,
    Emitter<KitchenState> emit,
  ) async {
    _pendingCreated = _pendingCreated || e.created;
    _debounce?.cancel();
    final completer = Completer<void>();
    _debounce = Timer(const Duration(milliseconds: 400), completer.complete);
    await completer.future;
    if (isClosed || _branchId == null) return;
    final before = state.tickets.map((t) => t.id).toSet();
    await _load(emit, alertOnNew: _pendingCreated, knownIds: before);
    _pendingCreated = false;
  }

  Future<void> _load(
    Emitter<KitchenState> emit, {
    bool alertOnNew = false,
    Set<String>? knownIds,
  }) async {
    final id = _branchId;
    if (id == null) return;
    final results = await Future.wait([_getTickets(id), _getStats(id)]);
    if (isClosed) return;
    final tr = results[0] as dynamic;
    final sr = results[1] as dynamic;

    KitchenStats? stats = state.stats;
    sr.fold((_) {}, (s) => stats = s as KitchenStats);

    tr.fold(
      (f) => emit(
        state.copyWith(
          status: state.tickets.isEmpty ? KitchenStatus.error : state.status,
          error: f.message,
          refreshing: false,
          stats: stats,
          message: state.tickets.isEmpty ? null : f.message,
          messageIsError: true,
        ),
      ),
      (list) {
        final tickets = list as List<KitchenTicket>;
        final hasNew =
            alertOnNew &&
            knownIds != null &&
            tickets.any((t) => !knownIds.contains(t.id));
        emit(
          state.copyWith(
            status: tickets.isEmpty
                ? KitchenStatus.empty
                : KitchenStatus.success,
            tickets: tickets,
            stats: stats,
            refreshing: false,
            alertSeq: hasNew ? state.alertSeq + 1 : state.alertSeq,
          ),
        );
      },
    );
  }

  // ---- mutations -------------------------------------------------------

  void _busy(Emitter<KitchenState> emit, String id, bool on) {
    final s = {...state.busyIds};
    on ? s.add(id) : s.remove(id);
    emit(state.copyWith(busyIds: s));
  }

  void _replace(
    Emitter<KitchenState> emit,
    KitchenTicket t, {
    String? message,
  }) {
    final list = [for (final x in state.tickets) x.id == t.id ? t : x];
    emit(state.copyWith(tickets: list, message: message));
  }

  Future<void> _onTicketAction(
    KitchenTicketActed e,
    Emitter<KitchenState> emit,
  ) async {
    _busy(emit, e.ticketId, true);
    final r = await _ticketAction(e.ticketId, e.action, note: e.note);
    _busy(emit, e.ticketId, false);
    r.fold(
      (f) => emit(state.copyWith(message: f.message, messageIsError: true)),
      (t) => _replace(emit, t),
    );
    add(const KitchenRealtime()); // refresh stats/counters (debounced)
  }

  Future<void> _onItemAction(
    KitchenItemActed e,
    Emitter<KitchenState> emit,
  ) async {
    final ticketId =
        state.tickets
            .where((t) => t.items.any((i) => i.id == e.itemId))
            .firstOrNull
            ?.id ??
        e.itemId;
    _busy(emit, ticketId, true);
    final r = await _itemAction(e.itemId, e.action, note: e.note);
    _busy(emit, ticketId, false);
    r.fold(
      (f) => emit(state.copyWith(message: f.message, messageIsError: true)),
      (_) => add(const KitchenRefreshed()),
    );
  }

  Future<void> _onPriority(
    KitchenPriorityChanged e,
    Emitter<KitchenState> emit,
  ) async {
    _busy(emit, e.ticketId, true);
    final r = await _setPriority(e.ticketId, e.priority);
    _busy(emit, e.ticketId, false);
    r.fold(
      (f) => emit(state.copyWith(message: f.message, messageIsError: true)),
      (t) => _replace(emit, t),
    );
  }

  Future<void> _onAssign(
    KitchenAssignToggled e,
    Emitter<KitchenState> emit,
  ) async {
    _busy(emit, e.ticketId, true);
    final r = await _assign(e.ticketId, e.staffId, assign: e.assign);
    _busy(emit, e.ticketId, false);
    r.fold(
      (f) => emit(state.copyWith(message: f.message, messageIsError: true)),
      (t) => _replace(emit, t),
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
