import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/entities/coupon.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/platform_admin.dart';
import '../../domain/repositories/platform_repositories.dart';
import '../datasources/platform_remote_data_source.dart';

/// Runs [body]; maps transport errors to [Failure].
Future<Either<Failure, T>> _guard<T>(Future<T> Function() body) async {
  try {
    return Right(await body());
  } on DioException catch (e) {
    return Left(mapDioError(e));
  }
}

class PlansRepositoryImpl implements PlansRepository {
  const PlansRepositoryImpl(this._ds);
  final PlatformRemoteDataSource _ds;

  @override
  Future<Either<Failure, Paginated<Plan>>> list({
    int page = 1,
    String? search,
  }) => _guard(() => _ds.plans(page, search));
  @override
  Future<Either<Failure, List<Plan>>> listAll() => _guard(_ds.allPlans);
  @override
  Future<Either<Failure, Plan>> get(String id) => _guard(() => _ds.plan(id));
  @override
  Future<Either<Failure, Plan>> create(PlanDraft d) =>
      _guard(() => _ds.createPlan(d));
  @override
  Future<Either<Failure, Plan>> update(String id, PlanDraft d) =>
      _guard(() => _ds.updatePlan(id, d));
  @override
  Future<Either<Failure, Unit>> delete(String id) => _guard(() async {
    await _ds.deletePlan(id);
    return unit;
  });
  @override
  Future<Either<Failure, List<CodeLabel>>> planTypes() => _guard(_ds.planTypes);
  @override
  Future<Either<Failure, List<CodeLabel>>> limitTypes() =>
      _guard(_ds.limitTypes);
  @override
  Future<Either<Failure, PlanLimit>> createLimit({
    required String planId,
    required String code,
    int? value,
  }) => _guard(() => _ds.createLimit(planId, code, value));
  @override
  Future<Either<Failure, PlanLimit>> updateLimit(String id, {int? value}) =>
      _guard(() => _ds.updateLimit(id, value));
  @override
  Future<Either<Failure, Unit>> deleteLimit(String id) => _guard(() async {
    await _ds.deleteLimit(id);
    return unit;
  });
}

class CouponsRepositoryImpl implements CouponsRepository {
  const CouponsRepositoryImpl(this._ds);
  final PlatformRemoteDataSource _ds;

  @override
  Future<Either<Failure, Paginated<Coupon>>> list({
    int page = 1,
    String? search,
  }) => _guard(() => _ds.coupons(page, search));
  @override
  Future<Either<Failure, Coupon>> create(CouponDraft d) =>
      _guard(() => _ds.createCoupon(d));
  @override
  Future<Either<Failure, Coupon>> update(String id, CouponDraft d) =>
      _guard(() => _ds.updateCoupon(id, d));
  @override
  Future<Either<Failure, Unit>> delete(String id) => _guard(() async {
    await _ds.deleteCoupon(id);
    return unit;
  });
  @override
  Future<Either<Failure, CouponValidation>> validate({
    required String code,
    required String planId,
  }) => _guard(() => _ds.validateCoupon(code, planId));
}

class AnnouncementsRepositoryImpl implements AnnouncementsRepository {
  const AnnouncementsRepositoryImpl(this._ds);
  final PlatformRemoteDataSource _ds;

  @override
  Future<Either<Failure, Paginated<Announcement>>> list({
    int page = 1,
    String? search,
  }) => _guard(() => _ds.announcements(page, search));
  @override
  Future<Either<Failure, Announcement>> create(AnnouncementDraft d) =>
      _guard(() => _ds.createAnnouncement(d));
  @override
  Future<Either<Failure, Announcement>> update(
    String id,
    AnnouncementDraft d,
  ) => _guard(() => _ds.updateAnnouncement(id, d));
  @override
  Future<Either<Failure, Unit>> delete(String id) => _guard(() async {
    await _ds.deleteAnnouncement(id);
    return unit;
  });
  @override
  Future<Either<Failure, List<BusinessOption>>> businessOptions() =>
      _guard(_ds.businessOptions);
  @override
  Future<Either<Failure, List<LiveAnnouncement>>> live() =>
      _guard(_ds.liveAnnouncements);
}

class PlatformAdminRepositoryImpl implements PlatformAdminRepository {
  const PlatformAdminRepositoryImpl(this._ds);
  final PlatformRemoteDataSource _ds;

  @override
  Future<Either<Failure, PlatformSettings>> getSettings() =>
      _guard(_ds.settings);
  @override
  Future<Either<Failure, PlatformSettings>> updateSettings(
    Map<String, Object?> changes,
  ) => _guard(() => _ds.updateSettings(changes));
  @override
  Future<Either<Failure, Paginated<AuditEntry>>> auditLogs({
    int page = 1,
    String? search,
    String? actions,
  }) => _guard(() => _ds.auditLogs(page, search, actions));
  @override
  Future<Either<Failure, List<CodeLabel>>> auditActions() =>
      _guard(_ds.auditActions);
  @override
  Future<Either<Failure, Paginated<SuperAdminAccount>>> superAdmins({
    int page = 1,
  }) => _guard(() => _ds.superAdmins(page));
  @override
  Future<Either<Failure, Unit>> registerSuperAdmin({
    required String email,
    required String password,
    required String passwordConfirm,
  }) => _guard(() async {
    await _ds.registerSuperAdmin(email, password, passwordConfirm);
    return unit;
  });
  @override
  Future<Either<Failure, SuperAdminAccount>> setSuperAdminActive(
    String id, {
    required bool active,
  }) => _guard(() => _ds.setSuperAdminActive(id, active));
}
