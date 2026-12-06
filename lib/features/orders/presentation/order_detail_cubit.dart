import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/realtime/realtime_service.dart';
import '../domain/order_entities.dart';
import '../domain/order_usecases.dart';

enum OrderDetailStatus { loading, ready, error, deleted }

class OrderDetailState extends Equatable {
  const OrderDetailState({
    this.status = OrderDetailStatus.loading,
    this.order,
    this.busy = false,
    this.error,
    this.toast,
    this.toastIsError = false,
  });

  final OrderDetailStatus status;
  final Order? order;
  final bool busy;
  final String? error;
  final String? toast;
  final bool toastIsError;

  OrderDetailState copyWith({
    OrderDetailStatus? status,
    Order? order,
    bool? busy,
    String? error,
    String? toast,
    bool toastIsError = false,
  }) => OrderDetailState(
    status: status ?? this.status,
    order: order ?? this.order,
    busy: busy ?? this.busy,
    error: error,
    toast: toast,
    toastIsError: toastIsError,
  );

  @override
  List<Object?> get props => [status, order, busy, error, toast, toastIsError];
}

class OrderDetailCubit extends Cubit<OrderDetailState> {
  OrderDetailCubit({
    required this.orderId,
    required GetOrder getOrder,
    required DeleteOrder deleteOrder,
    required ReleaseOrderTables releaseTables,
    required RefundPayment refundPayment,
    required EmailReceipt emailReceipt,
    required RealtimeService realtime,
  }) : _get = getOrder,
       _delete = deleteOrder,
       _release = releaseTables,
       _refund = refundPayment,
       _email = emailReceipt,
       super(const OrderDetailState()) {
    _subs = [
      realtime.events
          .where((e) => e.of('order') && (e.id == null || e.id == orderId))
          .listen((_) => _schedule()),
      realtime.events
          .where((e) => e.of('kitchen_ticket'))
          .listen((_) => _schedule()),
      realtime.reconnected.listen((_) => _schedule()),
    ];
  }

  final String orderId;
  final GetOrder _get;
  final DeleteOrder _delete;
  final ReleaseOrderTables _release;
  final RefundPayment _refund;
  final EmailReceipt _email;
  late final List<StreamSubscription<dynamic>> _subs;
  Timer? _live;

  void _schedule() {
    _live?.cancel();
    _live = Timer(const Duration(milliseconds: 400), () {
      if (!isClosed && state.status == OrderDetailStatus.ready && !state.busy) {
        load(silent: true);
      }
    });
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(status: OrderDetailStatus.loading));
    final r = await _get(orderId);
    if (isClosed) return;
    r.fold(
      (f) => emit(
        silent
            ? state.copyWith(toast: f.message, toastIsError: true)
            : state.copyWith(status: OrderDetailStatus.error, error: f.message),
      ),
      (o) => emit(state.copyWith(status: OrderDetailStatus.ready, order: o)),
    );
  }

  Future<void> releaseTables() => _act(() async {
    final r = await _release(orderId);
    return r.fold((f) => f.message, (_) => null);
  }, success: 'Tables released');

  Future<void> refund(String paymentId) => _act(() async {
    final r = await _refund(paymentId);
    return r.fold((f) => f.message, (_) => null);
  }, success: 'Payment refunded');

  Future<void> emailReceipt({String? email}) async {
    emit(state.copyWith(busy: true));
    final r = await _email(orderId, email: email);
    if (isClosed) return;
    r.fold(
      (f) => emit(
        state.copyWith(busy: false, toast: f.message, toastIsError: true),
      ),
      (m) => emit(state.copyWith(busy: false, toast: m)),
    );
  }

  Future<void> delete() async {
    emit(state.copyWith(busy: true));
    final r = await _delete(orderId);
    if (isClosed) return;
    r.fold(
      (f) => emit(
        state.copyWith(busy: false, toast: f.message, toastIsError: true),
      ),
      (_) =>
          emit(state.copyWith(busy: false, status: OrderDetailStatus.deleted)),
    );
  }

  Future<void> _act(
    Future<String?> Function() run, {
    required String success,
  }) async {
    emit(state.copyWith(busy: true));
    final err = await run();
    if (isClosed) return;
    if (err != null) {
      emit(state.copyWith(busy: false, toast: err, toastIsError: true));
      return;
    }
    emit(state.copyWith(busy: false, toast: success));
    await load(silent: true);
  }

  @override
  Future<void> close() {
    _live?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
