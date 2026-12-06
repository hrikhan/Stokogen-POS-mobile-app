import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/billing_entities.dart';
import '../entities/business_entities.dart';

abstract interface class BusinessRepository {
  Future<Either<Failure, Business>> getMine();
  Future<Either<Failure, Business>> update(BusinessUpdate update);

  /// [filePath] is a local image (max 2 MB).
  Future<Either<Failure, Business>> uploadLogo(String filePath);
  Future<Either<Failure, List<RefOption>>> timeZones();
  Future<Either<Failure, List<RefOption>>> currencies();
}

abstract interface class BranchAdminRepository {
  Future<Either<Failure, List<BranchDetail>>> list();
  Future<Either<Failure, BranchDetail>> create(BranchInput input);
  Future<Either<Failure, BranchDetail>> update(String id, BranchInput input);
  Future<Either<Failure, Unit>> delete(String id);
}

abstract interface class LoyaltyRepository {
  Future<Either<Failure, LoyaltySettings>> get();
  Future<Either<Failure, LoyaltySettings>> update(LoyaltySettings settings);
}

abstract interface class BillingRepository {
  /// `Right(null)` when the business has no subscription yet.
  Future<Either<Failure, SubscriptionInfo?>> currentSubscription();
  Future<Either<Failure, List<UsageLimit>>> usage();
  Future<Either<Failure, Paginated<Invoice>>> invoices({int page = 1});
  Future<Either<Failure, List<PlanOption>>> plans();
  Future<Either<Failure, Invoice>> requestPlan({
    required String planId,
    String? couponCode,
  });
  Future<Either<Failure, Invoice>> cancelPlanRequest(String invoiceId);
  Future<Either<Failure, CouponCheck>> validateCoupon({
    required String code,
    required String planId,
  });
  Future<Either<Failure, PaymentInfo>> paymentInfo();
}
