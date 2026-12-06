import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/entities/coupon.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/platform_admin.dart';
import '../../domain/usecases/admin_usecases.dart';
import '../../domain/usecases/announcement_usecases.dart';
import '../../domain/usecases/coupon_usecases.dart';
import '../../domain/usecases/plan_usecases.dart';
import 'paged_list_cubit.dart';

class PlansCubit extends PagedListCubit<Plan> {
  PlansCubit({
    required ListPlans list,
    required CreatePlan create,
    required UpdatePlan update,
    required DeletePlan delete,
    required GetPlanTypes planTypes,
  }) : _create = create,
       _update = update,
       _delete = delete,
       _planTypes = planTypes,
       super((p, s, _) => list(page: p, search: s));

  final CreatePlan _create;
  final UpdatePlan _update;
  final DeletePlan _delete;
  final GetPlanTypes _planTypes;

  Future<Either<Failure, List<CodeLabel>>> planTypes() => _planTypes();
  Future<bool> create(PlanDraft d) =>
      mutate(() => _create(d), success: 'Plan created');
  Future<bool> update(String id, PlanDraft d) =>
      mutate(() => _update(id, d), success: 'Plan updated');
  Future<bool> delete(String id) =>
      mutate(() => _delete(id), success: 'Plan deleted');
}

class CouponsCubit extends PagedListCubit<Coupon> {
  CouponsCubit({
    required ListCoupons list,
    required CreateCoupon create,
    required UpdateCoupon update,
    required DeleteCoupon delete,
    required ValidateCoupon validate,
    required ListAllPlans plans,
  }) : _create = create,
       _update = update,
       _delete = delete,
       _validate = validate,
       _plans = plans,
       super((p, s, _) => list(page: p, search: s));

  final CreateCoupon _create;
  final UpdateCoupon _update;
  final DeleteCoupon _delete;
  final ValidateCoupon _validate;
  final ListAllPlans _plans;

  Future<Either<Failure, List<Plan>>> plans() => _plans();
  Future<Either<Failure, CouponValidation>> validate(
    String code,
    String planId,
  ) => _validate(code: code, planId: planId);
  Future<bool> create(CouponDraft d) =>
      mutate(() => _create(d), success: 'Coupon created');
  Future<bool> update(String id, CouponDraft d) =>
      mutate(() => _update(id, d), success: 'Coupon updated');
  Future<bool> delete(String id) =>
      mutate(() => _delete(id), success: 'Coupon deleted');
}

class AnnouncementsCubit extends PagedListCubit<Announcement> {
  AnnouncementsCubit({
    required ListAnnouncements list,
    required CreateAnnouncement create,
    required UpdateAnnouncement update,
    required DeleteAnnouncement delete,
    required GetBusinessOptions businesses,
  }) : _create = create,
       _update = update,
       _delete = delete,
       _businesses = businesses,
       super((p, s, _) => list(page: p, search: s));

  final CreateAnnouncement _create;
  final UpdateAnnouncement _update;
  final DeleteAnnouncement _delete;
  final GetBusinessOptions _businesses;

  Future<Either<Failure, List<BusinessOption>>> businesses() => _businesses();
  Future<bool> create(AnnouncementDraft d) =>
      mutate(() => _create(d), success: 'Announcement published');
  Future<bool> update(String id, AnnouncementDraft d) =>
      mutate(() => _update(id, d), success: 'Announcement updated');
  Future<bool> delete(String id) =>
      mutate(() => _delete(id), success: 'Announcement deleted');
}

class AuditLogCubit extends PagedListCubit<AuditEntry> {
  AuditLogCubit({required ListAuditLogs list, required GetAuditActions actions})
    : _actions = actions,
      super((p, s, f) => list(page: p, search: s, actions: f['action']));

  final GetAuditActions _actions;
  Future<Either<Failure, List<CodeLabel>>> actions() => _actions();
}

class SuperAdminsCubit extends PagedListCubit<SuperAdminAccount> {
  SuperAdminsCubit({
    required ListSuperAdmins list,
    required RegisterSuperAdmin register,
    required SetSuperAdminActive setActive,
  }) : _register = register,
       _setActive = setActive,
       super((p, _, _) => list(page: p));

  final RegisterSuperAdmin _register;
  final SetSuperAdminActive _setActive;

  Future<bool> register(String email, String password, String confirm) =>
      mutate(
        () => _register(
          email: email,
          password: password,
          passwordConfirm: confirm,
        ),
        success: 'Super admin added',
      );

  Future<bool> setActive(SuperAdminAccount a, {required bool active}) => mutate(
    () => _setActive(a.id, active: active),
    success: active ? 'Super admin reactivated' : 'Super admin deactivated',
  );
}
