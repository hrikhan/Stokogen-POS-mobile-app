import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/announcement.dart';
import '../entities/coupon.dart';
import '../entities/plan.dart';
import '../entities/platform_admin.dart';

abstract interface class PlansRepository {
  Future<Either<Failure, Paginated<Plan>>> list({int page = 1, String? search});
  Future<Either<Failure, List<Plan>>> listAll();
  Future<Either<Failure, Plan>> get(String id);
  Future<Either<Failure, Plan>> create(PlanDraft draft);
  Future<Either<Failure, Plan>> update(String id, PlanDraft draft);
  Future<Either<Failure, Unit>> delete(String id);
  Future<Either<Failure, List<CodeLabel>>> planTypes();

  Future<Either<Failure, List<CodeLabel>>> limitTypes();
  Future<Either<Failure, PlanLimit>> createLimit({
    required String planId,
    required String code,
    int? value,
  });
  Future<Either<Failure, PlanLimit>> updateLimit(String id, {int? value});
  Future<Either<Failure, Unit>> deleteLimit(String id);
}

abstract interface class CouponsRepository {
  Future<Either<Failure, Paginated<Coupon>>> list({
    int page = 1,
    String? search,
  });
  Future<Either<Failure, Coupon>> create(CouponDraft draft);
  Future<Either<Failure, Coupon>> update(String id, CouponDraft draft);
  Future<Either<Failure, Unit>> delete(String id);
  Future<Either<Failure, CouponValidation>> validate({
    required String code,
    required String planId,
  });
}

abstract interface class AnnouncementsRepository {
  Future<Either<Failure, Paginated<Announcement>>> list({
    int page = 1,
    String? search,
  });
  Future<Either<Failure, Announcement>> create(AnnouncementDraft draft);
  Future<Either<Failure, Announcement>> update(
    String id,
    AnnouncementDraft draft,
  );
  Future<Either<Failure, Unit>> delete(String id);
  Future<Either<Failure, List<BusinessOption>>> businessOptions();

  /// Live announcements for the signed-in user (banner).
  Future<Either<Failure, List<LiveAnnouncement>>> live();
}

abstract interface class PlatformAdminRepository {
  Future<Either<Failure, PlatformSettings>> getSettings();
  Future<Either<Failure, PlatformSettings>> updateSettings(
    Map<String, Object?> changes,
  );

  Future<Either<Failure, Paginated<AuditEntry>>> auditLogs({
    int page = 1,
    String? search,
    String? actions,
  });
  Future<Either<Failure, List<CodeLabel>>> auditActions();

  Future<Either<Failure, Paginated<SuperAdminAccount>>> superAdmins({
    int page = 1,
  });
  Future<Either<Failure, Unit>> registerSuperAdmin({
    required String email,
    required String password,
    required String passwordConfirm,
  });
  Future<Either<Failure, SuperAdminAccount>> setSuperAdminActive(
    String id, {
    required bool active,
  });
}
