import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/customer_entities.dart';
import '../domain/customer_usecases.dart';

class CustomerDetailState extends Equatable {
  const CustomerDetailState({
    this.loading = true,
    this.customer,
    this.settings,
    this.transactions = const [],
    this.txPage = 1,
    this.txHasNext = false,
    this.loadingMore = false,
    this.adjusting = false,
    this.error,
    this.toast,
    this.deleted = false,
  });

  final bool loading;
  final Customer? customer;
  final LoyaltySettings? settings;
  final List<LoyaltyTransaction> transactions;
  final int txPage;
  final bool txHasNext;
  final bool loadingMore;
  final bool adjusting;
  final String? error;
  final String? toast;
  final bool deleted;

  CustomerDetailState copyWith({
    bool? loading,
    Customer? customer,
    LoyaltySettings? settings,
    List<LoyaltyTransaction>? transactions,
    int? txPage,
    bool? txHasNext,
    bool? loadingMore,
    bool? adjusting,
    String? error,
    String? toast,
    bool? deleted,
  }) => CustomerDetailState(
    loading: loading ?? this.loading,
    customer: customer ?? this.customer,
    settings: settings ?? this.settings,
    transactions: transactions ?? this.transactions,
    txPage: txPage ?? this.txPage,
    txHasNext: txHasNext ?? this.txHasNext,
    loadingMore: loadingMore ?? this.loadingMore,
    adjusting: adjusting ?? this.adjusting,
    error: error,
    toast: toast,
    deleted: deleted ?? this.deleted,
  );

  @override
  List<Object?> get props => [
    loading,
    customer,
    settings,
    transactions,
    txPage,
    txHasNext,
    loadingMore,
    adjusting,
    error,
    toast,
    deleted,
  ];
}

class CustomerDetailCubit extends Cubit<CustomerDetailState> {
  CustomerDetailCubit({
    required this.customerId,
    required GetCustomer getCustomer,
    required GetLoyaltySettings getSettings,
    required GetLoyaltyTransactions getTransactions,
    required AdjustLoyaltyPoints adjust,
    required DeleteCustomer deleteCustomer,
  }) : _getCustomer = getCustomer,
       _getSettings = getSettings,
       _getTx = getTransactions,
       _adjust = adjust,
       _delete = deleteCustomer,
       super(const CustomerDetailState());

  final String customerId;
  final GetCustomer _getCustomer;
  final GetLoyaltySettings _getSettings;
  final GetLoyaltyTransactions _getTx;
  final AdjustLoyaltyPoints _adjust;
  final DeleteCustomer _delete;

  Future<void> load() async {
    emit(
      CustomerDetailState(
        customer: state.customer,
        settings: state.settings,
        transactions: state.transactions,
      ),
    );
    final customerFuture = _getCustomer(customerId);
    final settingsFuture = _getSettings();
    final txFuture = _getTx(customerId);
    final customerResult = await customerFuture;
    final settingsResult = await settingsFuture;
    final txResult = await txFuture;
    if (isClosed) return;

    final customer = customerResult.fold((_) => null, (v) => v);
    if (customer == null) {
      emit(
        CustomerDetailState(
          loading: false,
          error: customerResult.fold((f) => f.message, (_) => null),
        ),
      );
      return;
    }
    // Loyalty is optional: a failure there must not hide the customer.
    final settings = settingsResult.fold((_) => null, (v) => v);
    final tx = txResult.fold((_) => null, (v) => v);
    emit(
      CustomerDetailState(
        loading: false,
        customer: customer,
        settings: settings,
        transactions: tx?.items ?? const <LoyaltyTransaction>[],
        txPage: tx?.page ?? 1,
        txHasNext: tx?.hasNext ?? false,
      ),
    );
  }

  Future<void> loadMoreTransactions() async {
    if (!state.txHasNext || state.loadingMore) return;
    emit(state.copyWith(loadingMore: true));
    final r = await _getTx(customerId, page: state.txPage + 1);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(loadingMore: false, toast: f.message)),
      (p) => emit(
        state.copyWith(
          transactions: [...state.transactions, ...p.items],
          txPage: p.page,
          txHasNext: p.hasNext,
          loadingMore: false,
        ),
      ),
    );
  }

  /// Returns true when the points were adjusted.
  Future<bool> adjust(int points, String note) async {
    if (points == 0) {
      emit(state.copyWith(toast: 'Points cannot be 0.'));
      return false;
    }
    if (note.trim().isEmpty) {
      emit(state.copyWith(toast: 'A note is required.'));
      return false;
    }
    emit(state.copyWith(adjusting: true));
    final r = await _adjust(customerId, points: points, note: note.trim());
    if (isClosed) return false;
    final failure = r.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(state.copyWith(adjusting: false, toast: failure.message));
      return false;
    }
    emit(state.copyWith(adjusting: false, toast: 'Points updated'));
    await load();
    return true;
  }

  Future<void> delete() async {
    final r = await _delete(customerId);
    if (isClosed) return;
    r.fold(
      (f) => emit(state.copyWith(toast: f.message)),
      (_) => emit(state.copyWith(deleted: true)),
    );
  }
}
