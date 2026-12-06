import 'package:dio/dio.dart';

import '../../../../core/network/paginated.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/entities/coupon.dart';
import '../../domain/entities/plan.dart';
import '../../domain/entities/platform_admin.dart';
import '../models/platform_models.dart';

/// All Super Admin platform endpoints. Throws [DioException]; repositories map it.
class PlatformRemoteDataSource {
  const PlatformRemoteDataSource(this._dio);
  final Dio _dio;

  JsonMap _q(String? search, [JsonMap? extra]) => {
    if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    ...?extra,
  };

  // ---- plans
  Future<Paginated<Plan>> plans(int page, String? search) => getPage(
    _dio,
    '/api/plans/',
    page: page,
    query: _q(search, {'ordering': 'plan_order_id'}),
    fromJson: PlatformModels.plan,
  );

  Future<List<Plan>> allPlans() => getAll(
    _dio,
    '/api/plans/',
    query: {'ordering': 'plan_order_id'},
    fromJson: PlatformModels.plan,
  );

  Future<Plan> plan(String id) async => PlatformModels.plan(
    unwrapObject(await _dio.get<dynamic>('/api/plans/$id/')),
  );

  Future<Plan> createPlan(PlanDraft d) async => PlatformModels.plan(
    unwrapObject(
      await _dio.post<dynamic>('/api/plans/', data: PlatformModels.planBody(d)),
    ),
  );

  Future<Plan> updatePlan(String id, PlanDraft d) async => PlatformModels.plan(
    unwrapObject(
      await _dio.patch<dynamic>(
        '/api/plans/$id/',
        data: PlatformModels.planBody(d),
      ),
    ),
  );

  Future<void> deletePlan(String id) => _dio.delete<dynamic>('/api/plans/$id/');

  Future<List<CodeLabel>> planTypes() async =>
      _codeLabels(await _dio.get<dynamic>('/api/plans/types/'));
  Future<List<CodeLabel>> limitTypes() async =>
      _codeLabels(await _dio.get<dynamic>('/api/plan-limits/types/'));

  List<CodeLabel> _codeLabels(Response<dynamic> res) {
    final body = res.data;
    final list = body is List
        ? body
        : (body is Map ? body['data'] as List? : null) ?? const [];
    return list.cast<JsonMap>().map(PlatformModels.codeLabel).toList();
  }

  Future<PlanLimit> createLimit(String planId, String code, int? value) async =>
      PlatformModels.limit(
        unwrapObject(
          await _dio.post<dynamic>(
            '/api/plan-limits/',
            data: {'plan_id': planId, 'code': code, 'limit_value': value},
          ),
        ),
      );

  Future<PlanLimit> updateLimit(String id, int? value) async =>
      PlatformModels.limit(
        unwrapObject(
          await _dio.patch<dynamic>(
            '/api/plan-limits/$id/',
            data: {'limit_value': value},
          ),
        ),
      );

  Future<void> deleteLimit(String id) =>
      _dio.delete<dynamic>('/api/plan-limits/$id/');

  // ---- coupons
  Future<Paginated<Coupon>> coupons(int page, String? search) => getPage(
    _dio,
    '/api/coupons/',
    page: page,
    query: _q(search),
    fromJson: PlatformModels.coupon,
  );

  Future<Coupon> createCoupon(CouponDraft d) async => PlatformModels.coupon(
    unwrapObject(
      await _dio.post<dynamic>(
        '/api/coupons/',
        data: PlatformModels.couponBody(d, forUpdate: false),
      ),
    ),
  );

  Future<Coupon> updateCoupon(String id, CouponDraft d) async =>
      PlatformModels.coupon(
        unwrapObject(
          await _dio.patch<dynamic>(
            '/api/coupons/$id/',
            data: PlatformModels.couponBody(d, forUpdate: true),
          ),
        ),
      );

  Future<void> deleteCoupon(String id) =>
      _dio.delete<dynamic>('/api/coupons/$id/');

  Future<CouponValidation> validateCoupon(String code, String planId) async =>
      PlatformModels.validation(
        unwrapObject(
          await _dio.post<dynamic>(
            '/api/coupons/validate/',
            data: {'code': code, 'plan_id': planId},
          ),
        ),
      );

  // ---- announcements
  Future<Paginated<Announcement>> announcements(int page, String? search) =>
      getPage(
        _dio,
        '/api/admin/announcements/',
        page: page,
        query: _q(search),
        fromJson: PlatformModels.announcement,
      );

  Future<Announcement> createAnnouncement(AnnouncementDraft d) async =>
      PlatformModels.announcement(
        unwrapObject(
          await _dio.post<dynamic>(
            '/api/admin/announcements/',
            data: PlatformModels.announcementBody(d, forUpdate: false),
          ),
        ),
      );

  Future<Announcement> updateAnnouncement(
    String id,
    AnnouncementDraft d,
  ) async => PlatformModels.announcement(
    unwrapObject(
      await _dio.patch<dynamic>(
        '/api/admin/announcements/$id/',
        data: PlatformModels.announcementBody(d, forUpdate: true),
      ),
    ),
  );

  Future<void> deleteAnnouncement(String id) =>
      _dio.delete<dynamic>('/api/admin/announcements/$id/');

  Future<List<BusinessOption>> businessOptions() => getAll(
    _dio,
    '/api/businesses/',
    fromJson: (j) => BusinessOption('${j['id']}', '${j['name'] ?? ''}'),
  );

  Future<List<LiveAnnouncement>> liveAnnouncements() async {
    final res = await _dio.get<dynamic>('/api/announcements/');
    final body = res.data;
    final list = (body is Map ? body['data'] : body) as List? ?? const [];
    return list.cast<JsonMap>().map(PlatformModels.live).toList();
  }

  // ---- settings / audit / super admins
  Future<PlatformSettings> settings() async => PlatformModels.settings(
    unwrapObject(await _dio.get<dynamic>('/api/admin/settings/')),
  );

  Future<PlatformSettings> updateSettings(Map<String, Object?> changes) async =>
      PlatformModels.settings(
        unwrapObject(
          await _dio.patch<dynamic>('/api/admin/settings/', data: changes),
        ),
      );

  Future<Paginated<AuditEntry>> auditLogs(
    int page,
    String? search,
    String? actions,
  ) => getPage(
    _dio,
    '/api/admin/audit-logs/',
    page: page,
    query: _q(search, {
      if (actions != null && actions.isNotEmpty) 'action': actions,
    }),
    fromJson: PlatformModels.audit,
  );

  Future<List<CodeLabel>> auditActions() async =>
      _codeLabels(await _dio.get<dynamic>('/api/admin/audit-logs/actions/'));

  Future<Paginated<SuperAdminAccount>> superAdmins(int page) => getPage(
    _dio,
    '/api/admin/super-admins/',
    page: page,
    fromJson: PlatformModels.superAdmin,
  );

  Future<void> registerSuperAdmin(
    String email,
    String password,
    String confirm,
  ) => _dio.post<dynamic>(
    '/api/auth/register/super-admin/',
    data: {'email': email, 'password': password, 'password_confirm': confirm},
  );

  Future<SuperAdminAccount> setSuperAdminActive(
    String id,
    bool active,
  ) async => PlatformModels.superAdmin(
    unwrapObject(
      await _dio.post<dynamic>(
        '/api/admin/super-admins/$id/${active ? 'reactivate' : 'deactivate'}/',
      ),
    ),
  );
}
