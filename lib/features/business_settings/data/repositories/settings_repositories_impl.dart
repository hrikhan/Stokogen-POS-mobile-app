import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/billing_entities.dart';
import '../../domain/entities/business_entities.dart';
import '../../domain/repositories/settings_repositories.dart';
import '../datasources/settings_remote_data_sources.dart';
import '../models/settings_mappers.dart';

Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
  try {
    return Right(await run());
  } on DioException catch (e) {
    return Left(mapDioError(e));
  } catch (_) {
    return const Left(UnknownFailure());
  }
}

class BusinessRepositoryImpl implements BusinessRepository {
  BusinessRepositoryImpl(this._remote);
  final BusinessRemoteDataSource _remote;

  // Reference data rarely changes: cache for the session.
  List<RefOption>? _zones;
  List<RefOption>? _currencies;

  @override
  Future<Either<Failure, Business>> getMine() =>
      _guard(() async => businessFrom(await _remote.getMine()));

  @override
  Future<Either<Failure, Business>> update(BusinessUpdate update) => _guard(
    () async => businessFrom(await _remote.patch(businessUpdateJson(update))),
  );

  @override
  Future<Either<Failure, Business>> uploadLogo(String filePath) =>
      _guard(() async => businessFrom(await _remote.uploadLogo(filePath)));

  @override
  Future<Either<Failure, List<RefOption>>> timeZones() => _guard(
    () async => _zones ??= (await _remote.timeZones())
        .map((z) => RefOption(z, z))
        .toList(),
  );

  @override
  Future<Either<Failure, List<RefOption>>> currencies() => _guard(
    () async => _currencies ??= (await _remote.currencies())
        .map(
          (c) => RefOption(
            '${c['code']}',
            '${c['code']} · ${c['name']}',
            symbol: '${c['symbol'] ?? ''}',
          ),
        )
        .toList(),
  );
}

class BranchAdminRepositoryImpl implements BranchAdminRepository {
  const BranchAdminRepositoryImpl(this._remote);
  final BranchAdminRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<BranchDetail>>> list() =>
      _guard(() async => (await _remote.list()).map(branchFrom).toList());

  @override
  Future<Either<Failure, BranchDetail>> create(BranchInput input) =>
      _guard(() async => branchFrom(await _remote.create(branchJson(input))));

  @override
  Future<Either<Failure, BranchDetail>> update(String id, BranchInput input) =>
      _guard(
        () async => branchFrom(await _remote.update(id, branchJson(input))),
      );

  @override
  Future<Either<Failure, Unit>> delete(String id) => _guard(() async {
    await _remote.delete(id);
    return unit;
  });
}

class LoyaltyRepositoryImpl implements LoyaltyRepository {
  const LoyaltyRepositoryImpl(this._remote);
  final LoyaltyRemoteDataSource _remote;

  @override
  Future<Either<Failure, LoyaltySettings>> get() =>
      _guard(() async => loyaltyFrom(await _remote.get()));

  @override
  Future<Either<Failure, LoyaltySettings>> update(LoyaltySettings settings) =>
      _guard(
        () async => loyaltyFrom(await _remote.patch(loyaltyJson(settings))),
      );
}

class BillingRepositoryImpl implements BillingRepository {
  const BillingRepositoryImpl(this._remote);
  final BillingRemoteDataSource _remote;

  @override
  Future<Either<Failure, SubscriptionInfo?>> currentSubscription() =>
      _guard(() async {
        final j = await _remote.currentSubscription();
        return j == null ? null : subscriptionFrom(j);
      });

  @override
  Future<Either<Failure, List<UsageLimit>>> usage() =>
      _guard(() async => (await _remote.usage()).map(usageFrom).toList());

  @override
  Future<Either<Failure, Paginated<Invoice>>> invoices({int page = 1}) =>
      _guard(() async {
        final p = await _remote.invoices(page);
        return Paginated<Invoice>(
          items: p.items.map(invoiceFrom).toList(),
          count: p.count,
          page: p.page,
          hasNext: p.hasNext,
        );
      });

  @override
  Future<Either<Failure, List<PlanOption>>> plans() => _guard(
    () async =>
        (await _remote.plans()).map(planFrom).where((p) => !p.isTrial).toList(),
  );

  @override
  Future<Either<Failure, Invoice>> requestPlan({
    required String planId,
    String? couponCode,
  }) => _guard(
    () async => invoiceFrom(await _remote.requestPlan(planId, couponCode)),
  );

  @override
  Future<Either<Failure, Invoice>> cancelPlanRequest(String invoiceId) =>
      _guard(() async => invoiceFrom(await _remote.cancel(invoiceId)));

  @override
  Future<Either<Failure, CouponCheck>> validateCoupon({
    required String code,
    required String planId,
  }) => _guard(
    () async => couponCheckFrom(await _remote.validateCoupon(code, planId)),
  );

  @override
  Future<Either<Failure, PaymentInfo>> paymentInfo() =>
      _guard(() async => paymentInfoFrom(await _remote.paymentInfo()));
}
