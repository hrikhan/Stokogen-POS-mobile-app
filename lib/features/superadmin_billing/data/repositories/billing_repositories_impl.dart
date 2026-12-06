import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/entities/overview.dart';
import '../../domain/entities/revenue.dart';
import '../../domain/repositories/billing_repositories.dart';
import '../datasources/billing_remote_data_source.dart';

Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
  try {
    return Right(await run());
  } on DioException catch (e) {
    return Left(mapDioError(e));
  } on FileSystemException {
    return const Left(
      UnknownFailure('Could not save the file on this device.'),
    );
  }
}

class PlatformRepositoryImpl implements PlatformRepository {
  const PlatformRepositoryImpl(this._remote);
  final BillingRemoteDataSource _remote;

  @override
  Future<Either<Failure, RevenueSummary>> revenue({
    String? dateFrom,
    String? dateTo,
    int months = 12,
  }) => _guard(() => _remote.revenue(dateFrom, dateTo, months));

  @override
  Future<Either<Failure, OverviewSummary>> overview({
    String? dateFrom,
    String? dateTo,
    int months = 12,
  }) => _guard(() => _remote.overview(dateFrom, dateTo, months));

  @override
  Future<Either<Failure, File>> exportPaymentsCsv({
    required String dateFrom,
    required String dateTo,
  }) => _guard(() => _remote.exportCsv(dateFrom, dateTo));
}

class BusinessRepositoryImpl implements BusinessRepository {
  const BusinessRepositoryImpl(this._remote);
  final BillingRemoteDataSource _remote;

  @override
  Future<Either<Failure, Paginated<BusinessSummary>>> list({
    int page = 1,
    String? search,
    String? subscriptionStatus,
  }) => _guard(() => _remote.businesses(page, search, subscriptionStatus));

  @override
  Future<Either<Failure, BusinessInsights>> insights(String id) =>
      _guard(() => _remote.insights(id));

  @override
  Future<Either<Failure, List<Plan>>> plans() => _guard(_remote.plans);

  @override
  Future<Either<Failure, List<String>>> timeZones() =>
      _guard(_remote.timeZones);

  @override
  Future<Either<Failure, List<({String code, String name})>>> currencies() =>
      _guard(_remote.currencies);

  @override
  Future<Either<Failure, String>> changeSubscription(
    String id, {
    required String planId,
    String? couponCode,
    PaymentInput? payment,
  }) => _guard(
    () => _remote.changeSubscription(id, {
      'plan_id': planId,
      if (couponCode != null && couponCode.isNotEmpty)
        'coupon_code': couponCode,
      if (payment != null) 'payment': payment.toJson(),
    }),
  );

  @override
  Future<Either<Failure, String>> grantTrial(
    String id, {
    required String planId,
    required int days,
  }) => _guard(() => _remote.grantTrial(id, {'plan_id': planId, 'days': days}));

  @override
  Future<Either<Failure, String>> extend(
    String id, {
    required int days,
    String? reason,
  }) => _guard(
    () => _remote.extend(id, {
      'days': days,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    }),
  );

  @override
  Future<Either<Failure, String>> suspend(
    String id, {
    required String reason,
  }) => _guard(() => _remote.suspend(id, reason));

  @override
  Future<Either<Failure, String>> reactivate(String id) =>
      _guard(() => _remote.reactivate(id));

  @override
  Future<Either<Failure, String>> resendLogin(String id) =>
      _guard(() => _remote.resendLogin(id));

  @override
  Future<Either<Failure, String>> register(RegisterBusinessInput i) => _guard(
    () => _remote.register({
      'email': i.email,
      'business_name': i.businessName,
      'contact_person': i.contactPerson,
      'business_address': i.address,
      'business_phone_number': i.phone,
      'business_email': i.businessEmail,
      if (i.website != null && i.website!.isNotEmpty)
        'business_website': i.website,
      'time_zone': ?i.timeZone,
      'currency': ?i.currency,
      'plan_id': ?i.planId,
      if (i.couponCode != null && i.couponCode!.isNotEmpty)
        'coupon_code': i.couponCode,
    }),
  );
}

class InvoiceRepositoryImpl implements InvoiceRepository {
  const InvoiceRepositoryImpl(this._remote);
  final BillingRemoteDataSource _remote;

  @override
  Future<Either<Failure, Paginated<Invoice>>> list({
    int page = 1,
    InvoiceFilter filter = const InvoiceFilter(),
  }) => _guard(() => _remote.invoices(page, filter));

  @override
  Future<Either<Failure, Invoice>> get(String id) =>
      _guard(() => _remote.invoice(id));

  @override
  Future<Either<Failure, Invoice>> recordPayment(
    String id,
    PaymentInput input,
  ) => _guard(() => _remote.recordPayment(id, input.toJson()));

  @override
  Future<Either<Failure, Invoice>> recordRefund(
    String id, {
    required String method,
    String? amount,
    String? reference,
    String? note,
    bool endSubscription = false,
  }) => _guard(
    () => _remote.recordRefund(id, {
      'method': method,
      if (amount != null && amount.isNotEmpty) 'amount': amount,
      if (reference != null && reference.isNotEmpty) 'reference': reference,
      if (note != null && note.isNotEmpty) 'note': note,
      'end_subscription': endSubscription,
    }),
  );

  @override
  Future<Either<Failure, Invoice>> voidInvoice(
    String id, {
    required String reason,
  }) => _guard(() => _remote.voidInvoice(id, reason));

  @override
  Future<Either<Failure, String>> send(String id) =>
      _guard(() => _remote.send(id));

  @override
  Future<Either<Failure, File>> printHtml(String id, String number) =>
      _guard(() => _remote.printHtml(id, number));

  @override
  Future<Either<Failure, Paginated<PaymentEntry>>> payments({
    int page = 1,
    String? kind,
    String? search,
  }) => _guard(() => _remote.payments(page, kind, search));
}
