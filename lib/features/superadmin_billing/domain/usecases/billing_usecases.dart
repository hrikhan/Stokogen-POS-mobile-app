import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/business.dart';
import '../entities/invoice.dart';
import '../entities/overview.dart';
import '../entities/revenue.dart';
import '../repositories/billing_repositories.dart';

// ---- platform
class GetRevenue {
  const GetRevenue(this._r);
  final PlatformRepository _r;
  Future<Either<Failure, RevenueSummary>> call({
    String? dateFrom,
    String? dateTo,
  }) => _r.revenue(dateFrom: dateFrom, dateTo: dateTo);
}

class GetOverview {
  const GetOverview(this._r);
  final PlatformRepository _r;
  Future<Either<Failure, OverviewSummary>> call({
    String? dateFrom,
    String? dateTo,
  }) => _r.overview(dateFrom: dateFrom, dateTo: dateTo);
}

class ExportPaymentsCsv {
  const ExportPaymentsCsv(this._r);
  final PlatformRepository _r;
  Future<Either<Failure, File>> call({
    required String dateFrom,
    required String dateTo,
  }) => _r.exportPaymentsCsv(dateFrom: dateFrom, dateTo: dateTo);
}

// ---- businesses
class ListBusinesses {
  const ListBusinesses(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, Paginated<BusinessSummary>>> call({
    int page = 1,
    String? search,
    String? status,
  }) => _r.list(page: page, search: search, subscriptionStatus: status);
}

class GetBusinessInsights {
  const GetBusinessInsights(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, BusinessInsights>> call(String id) => _r.insights(id);
}

class GetPlans {
  const GetPlans(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, List<Plan>>> call() => _r.plans();
}

class GetTimeZones {
  const GetTimeZones(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, List<String>>> call() => _r.timeZones();
}

class GetCurrencies {
  const GetCurrencies(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, List<({String code, String name})>>> call() =>
      _r.currencies();
}

class ChangeSubscription {
  const ChangeSubscription(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, String>> call(
    String id, {
    required String planId,
    String? couponCode,
    PaymentInput? payment,
  }) => _r.changeSubscription(
    id,
    planId: planId,
    couponCode: couponCode,
    payment: payment,
  );
}

class GrantTrial {
  const GrantTrial(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, String>> call(
    String id, {
    required String planId,
    required int days,
  }) => _r.grantTrial(id, planId: planId, days: days);
}

class ExtendSubscription {
  const ExtendSubscription(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, String>> call(
    String id, {
    required int days,
    String? reason,
  }) => _r.extend(id, days: days, reason: reason);
}

class SuspendBusiness {
  const SuspendBusiness(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, String>> call(String id, {required String reason}) =>
      _r.suspend(id, reason: reason);
}

class ReactivateBusiness {
  const ReactivateBusiness(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, String>> call(String id) => _r.reactivate(id);
}

class ResendLoginDetails {
  const ResendLoginDetails(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, String>> call(String id) => _r.resendLogin(id);
}

class RegisterBusiness {
  const RegisterBusiness(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, String>> call(RegisterBusinessInput input) =>
      _r.register(input);
}

// ---- invoices
class ListInvoices {
  const ListInvoices(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, Paginated<Invoice>>> call({
    int page = 1,
    InvoiceFilter filter = const InvoiceFilter(),
  }) => _r.list(page: page, filter: filter);
}

class GetInvoice {
  const GetInvoice(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, Invoice>> call(String id) => _r.get(id);
}

class RecordPayment {
  const RecordPayment(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, Invoice>> call(String id, PaymentInput input) =>
      _r.recordPayment(id, input);
}

class RecordRefund {
  const RecordRefund(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, Invoice>> call(
    String id, {
    required String method,
    String? amount,
    String? reference,
    String? note,
    bool endSubscription = false,
  }) => _r.recordRefund(
    id,
    method: method,
    amount: amount,
    reference: reference,
    note: note,
    endSubscription: endSubscription,
  );
}

class VoidInvoice {
  const VoidInvoice(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, Invoice>> call(String id, {required String reason}) =>
      _r.voidInvoice(id, reason: reason);
}

class SendInvoice {
  const SendInvoice(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, String>> call(String id) => _r.send(id);
}

class PrintInvoice {
  const PrintInvoice(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, File>> call(String id, String number) =>
      _r.printHtml(id, number);
}

class ListPayments {
  const ListPayments(this._r);
  final InvoiceRepository _r;
  Future<Either<Failure, Paginated<PaymentEntry>>> call({
    int page = 1,
    String? kind,
    String? search,
  }) => _r.payments(page: page, kind: kind, search: search);
}
