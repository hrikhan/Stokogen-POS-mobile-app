import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../entities/plan.dart';
import '../entities/platform_admin.dart';
import '../repositories/platform_repositories.dart';

class GetPlatformSettings {
  const GetPlatformSettings(this._r);
  final PlatformAdminRepository _r;
  Future<Either<Failure, PlatformSettings>> call() => _r.getSettings();
}

class UpdatePlatformSettings {
  const UpdatePlatformSettings(this._r);
  final PlatformAdminRepository _r;
  Future<Either<Failure, PlatformSettings>> call(
    Map<String, Object?> changes,
  ) => _r.updateSettings(changes);
}

class ListAuditLogs {
  const ListAuditLogs(this._r);
  final PlatformAdminRepository _r;
  Future<Either<Failure, Paginated<AuditEntry>>> call({
    int page = 1,
    String? search,
    String? actions,
  }) => _r.auditLogs(page: page, search: search, actions: actions);
}

class GetAuditActions {
  const GetAuditActions(this._r);
  final PlatformAdminRepository _r;
  Future<Either<Failure, List<CodeLabel>>> call() => _r.auditActions();
}

class ListSuperAdmins {
  const ListSuperAdmins(this._r);
  final PlatformAdminRepository _r;
  Future<Either<Failure, Paginated<SuperAdminAccount>>> call({int page = 1}) =>
      _r.superAdmins(page: page);
}

class RegisterSuperAdmin {
  const RegisterSuperAdmin(this._r);
  final PlatformAdminRepository _r;
  Future<Either<Failure, Unit>> call({
    required String email,
    required String password,
    required String passwordConfirm,
  }) => _r.registerSuperAdmin(
    email: email,
    password: password,
    passwordConfirm: passwordConfirm,
  );
}

class SetSuperAdminActive {
  const SetSuperAdminActive(this._r);
  final PlatformAdminRepository _r;
  Future<Either<Failure, SuperAdminAccount>> call(
    String id, {
    required bool active,
  }) => _r.setSuperAdminActive(id, active: active);
}
