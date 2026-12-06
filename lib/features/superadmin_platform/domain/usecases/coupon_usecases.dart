import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/coupon.dart';
import '../repositories/platform_repositories.dart';

class ListCoupons {
  const ListCoupons(this._r);
  final CouponsRepository _r;
  Future<Either<Failure, Paginated<Coupon>>> call({
    int page = 1,
    String? search,
  }) => _r.list(page: page, search: search);
}

class CreateCoupon {
  const CreateCoupon(this._r);
  final CouponsRepository _r;
  Future<Either<Failure, Coupon>> call(CouponDraft d) => _r.create(d);
}

class UpdateCoupon {
  const UpdateCoupon(this._r);
  final CouponsRepository _r;
  Future<Either<Failure, Coupon>> call(String id, CouponDraft d) =>
      _r.update(id, d);
}

class DeleteCoupon {
  const DeleteCoupon(this._r);
  final CouponsRepository _r;
  Future<Either<Failure, Unit>> call(String id) => _r.delete(id);
}

class ValidateCoupon {
  const ValidateCoupon(this._r);
  final CouponsRepository _r;
  Future<Either<Failure, CouponValidation>> call({
    required String code,
    required String planId,
  }) => _r.validate(code: code, planId: planId);
}
