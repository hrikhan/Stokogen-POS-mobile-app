import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/attendance_entities.dart';
import '../../domain/usecases/attendance_usecases.dart';
import 'paged_cubit.dart';

// ---------------- current shift / clock in-out ----------------

enum MyShiftStatus { loading, ready, error }

class MyShiftState extends Equatable {
  const MyShiftState({
    this.status = MyShiftStatus.loading,
    this.current,
    this.error,
    this.updating = false,
    this.message,
    this.messageIsError = false,
  });

  final MyShiftStatus status;
  final CurrentAttendance? current;
  final String? error;

  /// A clock in/out request is in flight.
  final bool updating;

  /// One-shot feedback (snackbar); cleared via [MyShiftCubit.messageShown].
  final String? message;
  final bool messageIsError;

  MyShiftState copyWith({
    MyShiftStatus? status,
    CurrentAttendance? current,
    String? error,
    bool? updating,
    String? message,
    bool? messageIsError,
    bool clearMessage = false,
  }) => MyShiftState(
    status: status ?? this.status,
    current: current ?? this.current,
    error: error,
    updating: updating ?? this.updating,
    message: clearMessage ? null : (message ?? this.message),
    messageIsError: clearMessage
        ? false
        : (messageIsError ?? (message != null ? false : this.messageIsError)),
  );

  @override
  List<Object?> get props => [
    status,
    current,
    error,
    updating,
    message,
    messageIsError,
  ];
}

class MyShiftCubit extends Cubit<MyShiftState> {
  MyShiftCubit(this._current, this._in, this._out)
    : super(const MyShiftState());

  final GetCurrentAttendanceUseCase _current;
  final ClockInUseCase _in;
  final ClockOutUseCase _out;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const MyShiftState());
    final r = await _current();
    r.fold(
      (f) =>
          emit(state.copyWith(status: MyShiftStatus.error, error: f.message)),
      (c) => emit(state.copyWith(status: MyShiftStatus.ready, current: c)),
    );
  }

  Future<bool> clockIn({String? note}) =>
      _act(() => _in(note: note), 'Clocked in');
  Future<bool> clockOut({String? note}) =>
      _act(() => _out(note: note), 'Clocked out');

  Future<bool> _act(
    Future<Either<Failure, AttendanceRecord>> Function() call,
    String ok,
  ) async {
    if (state.updating) return false;
    emit(state.copyWith(updating: true));
    final r = await call();
    final success = r.isRight();
    r.fold(
      (f) => emit(
        state.copyWith(
          updating: false,
          message: f.message,
          messageIsError: true,
        ),
      ),
      (_) => emit(state.copyWith(updating: false, message: ok)),
    );
    if (success) await load(silent: true);
    return success;
  }

  void messageShown() => emit(state.copyWith(clearMessage: true));
}

// ---------------- history (attendance) ----------------

class AttendanceHistoryCubit extends PagedCubit<AttendanceRecord> {
  AttendanceHistoryCubit(this._uc);
  final GetAttendanceHistoryUseCase _uc;

  @override
  Future<Either<Failure, Paginated<AttendanceRecord>>> fetch(int page) =>
      _uc(page: page);
}

// ---------------- my shifts (past week → next two weeks) ----------------

class MyShiftsCubit extends PagedCubit<Shift> {
  MyShiftsCubit(this._uc);
  final GetMyShiftsUseCase _uc;

  @override
  Future<Either<Failure, Paginated<Shift>>> fetch(int page) {
    final f = DateFormat('yyyy-MM-dd');
    final now = DateTime.now();
    return _uc(
      dateFrom: f.format(now.subtract(const Duration(days: 7))),
      dateTo: f.format(now.add(const Duration(days: 14))),
      page: page,
    );
  }
}
