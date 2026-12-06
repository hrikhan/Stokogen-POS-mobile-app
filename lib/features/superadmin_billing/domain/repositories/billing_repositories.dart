import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/business.dart';
import '../entities/invoice.dart';
import '../entities/overview.dart';
import '../entities/revenue.dart';

abstract interface class PlatformRepository {
  Future<Either<Failure, RevenueSummary>> revenue({
    String? dateFrom,
    String? dateTo,
    int months = 12,
  });
  Future<Either<Failure, OverviewSummary>> overview({
    String? dateFrom,
    String? dateTo,
    int months = 12,
  });

  /// Downloads the payments CSV to a temp file and returns it.
  Future<Either<Failure, File>> exportPaymentsCsv({
    required String dateFrom,
    required String dateTo,
  });
}

abstract interface class BusinessRepository {
  Future<Either<Failure, Paginated<BusinessSummary>>> list({
    int page = 1,
    String? search,
    String? subscriptionStatus,
  });
  Future<Either<Failure, BusinessInsights>> insights(String id);
  Future<Either<Failure, List<Plan>>> plans();
  Future<Either<Failure, List<String>>> timeZones();
  Future<Either<Failure, List<({String code, String name})>>> currencies();

  Future<Either<Failure, String>> changeSubscription(
    String id, {
    required String planId,
    String? couponCode,
    PaymentInput? payment,
  });
  Future<Either<Failure, String>> grantTrial(
    String id, {
    required String planId,
    required int days,
  });
  Future<Either<Failure, String>> extend(
    String id, {
    required int days,
    String? reason,
  });
  Future<Either<Failure, String>> suspend(String id, {required String reason});
  Future<Either<Failure, String>> reactivate(String id);
  Future<Either<Failure, String>> resendLogin(String id);
  Future<Either<Failure, String>> register(RegisterBusinessInput input);
}

abstract interface class InvoiceRepository {
  Future<Either<Failure, Paginated<Invoice>>> list({
    int page = 1,
    InvoiceFilter filter = const InvoiceFilter(),
  });
  Future<Either<Failure, Invoice>> get(String id);
  Future<Either<Failure, Invoice>> recordPayment(String id, PaymentInput input);
  Future<Either<Failure, Invoice>> recordRefund(
    String id, {
    required String method,
    String? amount,
    String? reference,
    String? note,
    bool endSubscription = false,
  });
  Future<Either<Failure, Invoice>> voidInvoice(
    String id, {
    required String reason,
  });
  Future<Either<Failure, String>> send(String id);

  /// Downloads the printable HTML to a temp file.
  Future<Either<Failure, File>> printHtml(String id, String number);
  Future<Either<Failure, Paginated<PaymentEntry>>> payments({
    int page = 1,
    String? kind,
    String? search,
  });
}
