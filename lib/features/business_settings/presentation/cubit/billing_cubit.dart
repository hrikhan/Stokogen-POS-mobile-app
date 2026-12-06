import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/billing_entities.dart';
import '../../domain/usecases/settings_usecases.dart';

enum BillingStatus { loading, ready, error }

class BillingState extends Equatable {
  const BillingState({
    this.status = BillingStatus.loading,
    this.subscription,
    this.usage = const [],
    this.invoices = const [],
    this.hasMoreInvoices = false,
    this.page = 1,
    this.paymentInfo,
    this.error,
    this.loadingMore = false,
    this.busy = false,
    this.notice,
  });

  final BillingStatus status;
  final SubscriptionInfo? subscription;
  final List<UsageLimit> usage;
  final List<Invoice> invoices;
  final bool hasMoreInvoices;
  final int page;
  final PaymentInfo? paymentInfo;
  final String? error;
  final bool loadingMore;
  final bool busy;
  final String? notice;

  BillingState copyWith({
    BillingStatus? status,
    SubscriptionInfo? subscription,
    List<UsageLimit>? usage,
    List<Invoice>? invoices,
    bool? hasMoreInvoices,
    int? page,
    PaymentInfo? paymentInfo,
    String? error,
    bool? loadingMore,
    bool? busy,
    String? notice,
    bool clearError = false,
  }) => BillingState(
    status: status ?? this.status,
    subscription: subscription ?? this.subscription,
    usage: usage ?? this.usage,
    invoices: invoices ?? this.invoices,
    hasMoreInvoices: hasMoreInvoices ?? this.hasMoreInvoices,
    page: page ?? this.page,
    paymentInfo: paymentInfo ?? this.paymentInfo,
    error: clearError ? null : (error ?? this.error),
    loadingMore: loadingMore ?? this.loadingMore,
    busy: busy ?? this.busy,
    notice: notice,
  );

  @override
  List<Object?> get props => [
    status,
    subscription,
    usage,
    invoices,
    hasMoreInvoices,
    page,
    paymentInfo,
    error,
    loadingMore,
    busy,
    notice,
  ];
}

class BillingCubit extends Cubit<BillingState> {
  BillingCubit({
    required GetCurrentSubscription subscription,
    required GetPlanUsage usage,
    required GetMyInvoices invoices,
    required GetPaymentInfo paymentInfo,
    required CancelPlanRequest cancel,
  }) : _sub = subscription,
       _usage = usage,
       _invoices = invoices,
       _paymentInfo = paymentInfo,
       _cancel = cancel,
       super(const BillingState());

  final GetCurrentSubscription _sub;
  final GetPlanUsage _usage;
  final GetMyInvoices _invoices;
  final GetPaymentInfo _paymentInfo;
  final CancelPlanRequest _cancel;

  Future<void> load() async {
    final first =
        state.status == BillingStatus.loading ||
        state.status == BillingStatus.error;
    if (first) {
      emit(state.copyWith(status: BillingStatus.loading, clearError: true));
    }

    // Start all requests, then await: they run in parallel.
    final subF = _sub();
    final usageF = _usage();
    final invF = _invoices(page: 1);
    final infoF = _paymentInfo();
    final sub = await subF;
    final usage = await usageF;
    final inv = await invF;
    final info = await infoF;
    if (isClosed) return;

    // The subscription + invoices are essential; usage and payment info degrade gracefully.
    final essentialFail =
        sub.fold<String?>((f) => f.message, (_) => null) ??
        inv.fold<String?>((f) => f.message, (_) => null);
    if (essentialFail != null) {
      emit(
        first
            ? state.copyWith(status: BillingStatus.error, error: essentialFail)
            : state.copyWith(error: essentialFail),
      );
      return;
    }

    var next = const BillingState(status: BillingStatus.ready);
    sub.fold(
      (_) {},
      (v) => next = BillingState(status: BillingStatus.ready, subscription: v),
    );
    usage.fold((_) {}, (v) => next = next.copyWith(usage: v));
    inv.fold(
      (_) {},
      (p) => next = next.copyWith(
        invoices: p.items,
        hasMoreInvoices: p.hasNext,
        page: 1,
      ),
    );
    info.fold((_) {}, (v) => next = next.copyWith(paymentInfo: v));
    emit(next);
  }

  Future<void> loadMoreInvoices() async {
    if (!state.hasMoreInvoices || state.loadingMore) return;
    emit(state.copyWith(loadingMore: true));
    final r = await _invoices(page: state.page + 1);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loadingMore: false, error: f.message)),
      (p) => emit(
        state.copyWith(
          loadingMore: false,
          invoices: [...state.invoices, ...p.items],
          hasMoreInvoices: p.hasNext,
          page: p.page,
        ),
      ),
    );
  }

  Future<void> cancelRequest(String invoiceId) async {
    emit(state.copyWith(busy: true, clearError: true));
    final r = await _cancel(invoiceId);
    if (isClosed) return;
    await r.fold(
      (f) async => emit(state.copyWith(busy: false, error: f.message)),
      (_) async {
        emit(state.copyWith(busy: false, notice: 'Plan request cancelled'));
        await load();
      },
    );
  }
}
