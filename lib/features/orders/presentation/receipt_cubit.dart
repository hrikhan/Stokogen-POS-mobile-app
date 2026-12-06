import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/order_entities.dart';
import '../domain/order_usecases.dart';

enum ReceiptStatus { loading, ready, error }

class ReceiptState extends Equatable {
  const ReceiptState({
    this.status = ReceiptStatus.loading,
    this.receipt,
    this.error,
    this.busy = false,
    this.toast,
    this.toastIsError = false,
  });
  final ReceiptStatus status;
  final Receipt? receipt;
  final String? error;
  final bool busy;
  final String? toast;
  final bool toastIsError;

  ReceiptState copyWith({
    ReceiptStatus? status,
    Receipt? receipt,
    String? error,
    bool? busy,
    String? toast,
    bool toastIsError = false,
  }) => ReceiptState(
    status: status ?? this.status,
    receipt: receipt ?? this.receipt,
    error: error,
    busy: busy ?? this.busy,
    toast: toast,
    toastIsError: toastIsError,
  );

  @override
  List<Object?> get props => [
    status,
    receipt,
    error,
    busy,
    toast,
    toastIsError,
  ];
}

class ReceiptCubit extends Cubit<ReceiptState> {
  ReceiptCubit({
    required this.orderId,
    required GetReceipt getReceipt,
    required EmailReceipt emailReceipt,
  }) : _get = getReceipt,
       _email = emailReceipt,
       super(const ReceiptState());

  final String orderId;
  final GetReceipt _get;
  final EmailReceipt _email;

  Future<void> load() async {
    emit(state.copyWith(status: ReceiptStatus.loading));
    final r = await _get(orderId);
    if (isClosed) return;
    r.fold(
      (f) =>
          emit(state.copyWith(status: ReceiptStatus.error, error: f.message)),
      (v) => emit(state.copyWith(status: ReceiptStatus.ready, receipt: v)),
    );
  }

  Future<void> email({String? to}) async {
    emit(state.copyWith(busy: true));
    final r = await _email(orderId, email: to);
    if (isClosed) return;
    r.fold(
      (f) => emit(
        state.copyWith(busy: false, toast: f.message, toastIsError: true),
      ),
      (m) => emit(state.copyWith(busy: false, toast: m)),
    );
  }
}
