import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/usecases/billing_usecases.dart';
import 'business_detail_cubit.dart' show DetailStatus;
import 'notice.dart';

class InvoiceDetailState extends Equatable {
  const InvoiceDetailState({
    this.status = DetailStatus.loading,
    this.invoice,
    this.error,
    this.busy = false,
    this.notice,
    this.file,
  });
  final DetailStatus status;
  final Invoice? invoice;
  final String? error;
  final bool busy;
  final Notice? notice;

  /// Printable HTML ready to share.
  final File? file;

  InvoiceDetailState copyWith({
    DetailStatus? status,
    Invoice? invoice,
    String? error,
    bool? busy,
    Notice? notice,
    File? file,
  }) => InvoiceDetailState(
    status: status ?? this.status,
    invoice: invoice ?? this.invoice,
    error: error,
    busy: busy ?? this.busy,
    notice: notice ?? this.notice,
    file: file,
  );

  @override
  List<Object?> get props => [status, invoice, error, busy, notice, file];
}

class InvoiceDetailCubit extends Cubit<InvoiceDetailState> {
  InvoiceDetailCubit(
    this.invoiceId,
    this._get,
    this._pay,
    this._refund,
    this._void,
    this._send,
    this._print,
  ) : super(const InvoiceDetailState());

  final String invoiceId;
  final GetInvoice _get;
  final RecordPayment _pay;
  final RecordRefund _refund;
  final VoidInvoice _void;
  final SendInvoice _send;
  final PrintInvoice _print;
  int _n = 0;

  /// Set when something changed so list screens can refresh on return.
  bool changed = false;

  Future<void> load() async {
    emit(state.copyWith(status: DetailStatus.loading));
    (await _get(invoiceId)).fold(
      (f) => emit(state.copyWith(status: DetailStatus.error, error: f.message)),
      (i) => emit(state.copyWith(status: DetailStatus.success, invoice: i)),
    );
  }

  Future<bool> _run(
    Future<Either<Failure, Invoice>> Function() action,
    String success,
  ) async {
    if (state.busy) return false;
    emit(state.copyWith(busy: true));
    final r = await action();
    return r.fold(
      (f) {
        emit(
          state.copyWith(
            busy: false,
            notice: Notice(++_n, f.message, error: true),
          ),
        );
        return false;
      },
      (inv) {
        changed = true;
        emit(
          state.copyWith(
            busy: false,
            invoice: inv,
            notice: Notice(++_n, success),
          ),
        );
        return true;
      },
    );
  }

  Future<bool> recordPayment(PaymentInput input) async {
    final ok = await _run(() => _pay(invoiceId, input), 'Payment recorded');
    // The response can be a slim object; always refetch the full invoice.
    if (ok) await _reload();
    return ok;
  }

  Future<bool> recordRefund({
    required String method,
    String? amount,
    String? reference,
    String? note,
    bool endSubscription = false,
  }) async {
    final ok = await _run(
      () => _refund(
        invoiceId,
        method: method,
        amount: amount,
        reference: reference,
        note: note,
        endSubscription: endSubscription,
      ),
      'Refund recorded',
    );
    if (ok) await _reload();
    return ok;
  }

  Future<bool> voidInvoice(String reason) async {
    final ok = await _run(
      () => _void(invoiceId, reason: reason),
      'Invoice voided',
    );
    if (ok) await _reload();
    return ok;
  }

  Future<void> _reload() async {
    (await _get(
      invoiceId,
    )).fold((_) {}, (i) => emit(state.copyWith(invoice: i)));
  }

  Future<void> send() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    (await _send(invoiceId)).fold(
      (f) => emit(
        state.copyWith(
          busy: false,
          notice: Notice(++_n, f.message, error: true),
        ),
      ),
      (m) => emit(state.copyWith(busy: false, notice: Notice(++_n, m))),
    );
  }

  Future<void> print() async {
    final inv = state.invoice;
    if (inv == null || state.busy) return;
    emit(state.copyWith(busy: true));
    (await _print(inv.id, inv.number)).fold(
      (f) => emit(
        state.copyWith(
          busy: false,
          notice: Notice(++_n, f.message, error: true),
        ),
      ),
      (file) => emit(state.copyWith(busy: false, file: file)),
    );
  }
}
