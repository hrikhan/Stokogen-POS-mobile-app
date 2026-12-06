import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/billing_entities.dart';
import '../entities/business_entities.dart';
import '../repositories/settings_repositories.dart';

// ---- Business profile
class GetMyBusiness {
  const GetMyBusiness(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, Business>> call() => _r.getMine();
}

class UpdateMyBusiness {
  const UpdateMyBusiness(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, Business>> call(BusinessUpdate u) => _r.update(u);
}

class UploadBusinessLogo {
  const UploadBusinessLogo(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, Business>> call(String path) => _r.uploadLogo(path);
}

class GetTimeZones {
  const GetTimeZones(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, List<RefOption>>> call() => _r.timeZones();
}

class GetCurrencies {
  const GetCurrencies(this._r);
  final BusinessRepository _r;
  Future<Either<Failure, List<RefOption>>> call() => _r.currencies();
}

// ---- Branches
class ListBranchesAdmin {
  const ListBranchesAdmin(this._r);
  final BranchAdminRepository _r;
  Future<Either<Failure, List<BranchDetail>>> call() => _r.list();
}

class CreateBranch {
  const CreateBranch(this._r);
  final BranchAdminRepository _r;
  Future<Either<Failure, BranchDetail>> call(BranchInput i) => _r.create(i);
}

class UpdateBranch {
  const UpdateBranch(this._r);
  final BranchAdminRepository _r;
  Future<Either<Failure, BranchDetail>> call(String id, BranchInput i) =>
      _r.update(id, i);
}

class DeleteBranch {
  const DeleteBranch(this._r);
  final BranchAdminRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.delete(id);
}

// ---- Loyalty
class GetLoyaltySettings {
  const GetLoyaltySettings(this._r);
  final LoyaltyRepository _r;
  Future<Either<Failure, LoyaltySettings>> call() => _r.get();
}

class UpdateLoyaltySettings {
  const UpdateLoyaltySettings(this._r);
  final LoyaltyRepository _r;
  Future<Either<Failure, LoyaltySettings>> call(LoyaltySettings s) =>
      _r.update(s);
}

// ---- Billing
class GetCurrentSubscription {
  const GetCurrentSubscription(this._r);
  final BillingRepository _r;
  Future<Either<Failure, SubscriptionInfo?>> call() => _r.currentSubscription();
}

class GetPlanUsage {
  const GetPlanUsage(this._r);
  final BillingRepository _r;
  Future<Either<Failure, List<UsageLimit>>> call() => _r.usage();
}

class GetMyInvoices {
  const GetMyInvoices(this._r);
  final BillingRepository _r;
  Future<Either<Failure, Paginated<Invoice>>> call({int page = 1}) =>
      _r.invoices(page: page);
}

class GetPlans {
  const GetPlans(this._r);
  final BillingRepository _r;
  Future<Either<Failure, List<PlanOption>>> call() => _r.plans();
}

class RequestPlan {
  const RequestPlan(this._r);
  final BillingRepository _r;
  Future<Either<Failure, Invoice>> call({
    required String planId,
    String? couponCode,
  }) => _r.requestPlan(planId: planId, couponCode: couponCode);
}

class CancelPlanRequest {
  const CancelPlanRequest(this._r);
  final BillingRepository _r;
  Future<Either<Failure, Invoice>> call(String invoiceId) =>
      _r.cancelPlanRequest(invoiceId);
}

class ValidateCoupon {
  const ValidateCoupon(this._r);
  final BillingRepository _r;
  Future<Either<Failure, CouponCheck>> call({
    required String code,
    required String planId,
  }) => _r.validateCoupon(code: code, planId: planId);
}

class GetPaymentInfo {
  const GetPaymentInfo(this._r);
  final BillingRepository _r;
  Future<Either<Failure, PaymentInfo>> call() => _r.paymentInfo();
}
