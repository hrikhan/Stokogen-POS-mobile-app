import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/reservation_entities.dart';
import '../domain/reservation_usecases.dart';

class ReservationFormState extends Equatable {
  const ReservationFormState({
    required this.draft,
    this.customerLabel,
    this.availability,
    this.checking = false,
    this.availabilityError,
    this.saving = false,
    this.error,
    this.saved,
  });

  final ReservationDraft draft;

  /// Display name of the selected registered customer.
  final String? customerLabel;
  final Availability? availability;
  final bool checking;
  final String? availabilityError;
  final bool saving;
  final String? error;
  final Reservation? saved;

  ReservationFormState copyWith({
    ReservationDraft? draft,
    String? customerLabel,
    bool clearCustomer = false,
    Availability? availability,
    bool clearAvailability = false,
    bool? checking,
    String? availabilityError,
    bool clearAvailabilityError = false,
    bool? saving,
    String? error,
    bool clearError = false,
    Reservation? saved,
  }) => ReservationFormState(
    draft: draft ?? this.draft,
    customerLabel: clearCustomer ? null : (customerLabel ?? this.customerLabel),
    availability: clearAvailability
        ? null
        : (availability ?? this.availability),
    checking: checking ?? this.checking,
    availabilityError: clearAvailabilityError
        ? null
        : (availabilityError ?? this.availabilityError),
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [
    draft,
    customerLabel,
    availability,
    checking,
    availabilityError,
    saving,
    error,
    saved,
  ];
}

/// Create/edit form. Checks table availability (debounced) whenever the
/// date, time, duration or guest count changes.
class ReservationFormCubit extends Cubit<ReservationFormState> {
  ReservationFormCubit({
    required this.branchId,
    required SaveReservation save,
    required CheckAvailability checkAvailability,
    this.editing,
    required ReservationDraft initial,
    String? customerLabel,
  }) : _save = save,
       _check = checkAvailability,
       super(
         ReservationFormState(draft: initial, customerLabel: customerLabel),
       );

  final String branchId;
  final Reservation? editing;
  final SaveReservation _save;
  final CheckAvailability _check;
  Timer? _debounce;

  bool get isEdit => editing != null;

  void init() => _scheduleCheck(immediate: true);

  void _update(
    ReservationDraft d, {
    bool recheck = false,
    bool clearCustomer = false,
  }) {
    emit(
      state.copyWith(draft: d, clearError: true, clearCustomer: clearCustomer),
    );
    if (recheck) _scheduleCheck();
  }

  void setDate(String v) => _update(_copy(date: v), recheck: true);
  void setTime(String v) => _update(_copy(time: v), recheck: true);
  void setDuration(int v) =>
      _update(_copy(durationMinutes: v.clamp(15, 720)), recheck: true);
  void setGuests(int v) =>
      _update(_copy(guests: v.clamp(1, 500)), recheck: true);
  void setStatus(ReservationStatus v) => _update(_copy(status: v));
  void setSource(ReservationSource v) => _update(_copy(source: v));
  void setNote(String v) => _update(_copy(note: v));
  void setGuestName(String v) => _update(_copy(guestName: v));
  void setGuestPhone(String v) => _update(_copy(guestPhone: v));

  void setCustomer(String id, String label) {
    _update(_copy(customerId: id, setCustomer: true));
    emit(state.copyWith(customerLabel: label));
  }

  void useGuest() => _update(_copy(setCustomer: true), clearCustomer: true);

  void toggleTable(String id) {
    final ids = [...state.draft.tableIds];
    ids.contains(id) ? ids.remove(id) : ids.add(id);
    _update(_copy(tableIds: ids));
  }

  ReservationDraft _copy({
    String? date,
    String? time,
    int? guests,
    int? durationMinutes,
    ReservationStatus? status,
    ReservationSource? source,
    String? customerId,
    bool setCustomer = false,
    String? guestName,
    String? guestPhone,
    List<String>? tableIds,
    String? note,
  }) {
    final d = state.draft;
    return ReservationDraft(
      date: date ?? d.date,
      time: time ?? d.time,
      guests: guests ?? d.guests,
      durationMinutes: durationMinutes ?? d.durationMinutes,
      status: status ?? d.status,
      source: source ?? d.source,
      customerId: setCustomer ? customerId : d.customerId,
      guestName: guestName ?? d.guestName,
      guestPhone: guestPhone ?? d.guestPhone,
      tableIds: tableIds ?? d.tableIds,
      note: note ?? d.note,
    );
  }

  void _scheduleCheck({bool immediate = false}) {
    _debounce?.cancel();
    _debounce = Timer(
      immediate ? Duration.zero : const Duration(milliseconds: 450),
      _checkNow,
    );
  }

  Future<void> _checkNow() async {
    if (isClosed) return;
    emit(state.copyWith(checking: true, clearAvailabilityError: true));
    final d = state.draft;
    final r = await _check(
      branchId: branchId,
      date: d.date,
      time: d.time,
      durationMinutes: d.durationMinutes,
      guests: d.guests,
    );
    if (isClosed) return;
    // Ignore stale answers if the inputs changed meanwhile.
    final now = state.draft;
    if (now.date != d.date ||
        now.time != d.time ||
        now.durationMinutes != d.durationMinutes ||
        now.guests != d.guests) {
      return;
    }
    r.fold(
      (f) => emit(
        state.copyWith(
          checking: false,
          availabilityError: f.message,
          clearAvailability: true,
        ),
      ),
      (a) => emit(state.copyWith(checking: false, availability: a)),
    );
  }

  /// Seats of the picked tables.
  int get pickedCapacity {
    final a = state.availability;
    if (a == null) return 0;
    return a.tables
        .where((t) => state.draft.tableIds.contains(t.id))
        .fold(0, (s, t) => s + t.capacity);
  }

  Future<void> submit() async {
    final d = state.draft;
    if (d.customerId == null && d.guestName.trim().isEmpty) {
      emit(state.copyWith(error: 'Pick a customer or enter the guest name.'));
      return;
    }
    if (d.tableIds.isNotEmpty &&
        pickedCapacity > 0 &&
        pickedCapacity < d.guests) {
      emit(
        state.copyWith(
          error:
              'The selected tables seat $pickedCapacity but there are ${d.guests} guests.',
        ),
      );
      return;
    }
    emit(state.copyWith(saving: true, clearError: true));
    final r = await _save(branchId, d, id: editing?.id);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(saving: false, error: f.message)),
      (res) => emit(state.copyWith(saving: false, saved: res)),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
