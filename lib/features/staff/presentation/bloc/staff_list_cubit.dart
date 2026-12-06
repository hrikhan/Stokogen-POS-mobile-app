import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/paginated.dart';
import '../../domain/entities/staff_member.dart';
import '../../domain/usecases/staff_usecases.dart';
import 'paged_cubit.dart';

class StaffListCubit extends PagedCubit<StaffMember> {
  StaffListCubit({
    required GetStaffPageUseCase getStaff,
    required DeleteStaffUseCase deleteStaff,
    required ResendStaffLoginUseCase resendLogin,
    required this.branchId,
  }) : _get = getStaff,
       _delete = deleteStaff,
       _resend = resendLogin;

  final GetStaffPageUseCase _get;
  final DeleteStaffUseCase _delete;
  final ResendStaffLoginUseCase _resend;
  final String? branchId;

  String _search = '';
  String? _role;

  String? get role => _role;

  @override
  Future<Either<Failure, Paginated<StaffMember>>> fetch(int page) =>
      _get(page: page, search: _search, role: _role, branchId: branchId);

  void setSearch(String v) {
    if (v.trim() == _search) return;
    _search = v.trim();
    load();
  }

  void setRole(String? apiRole) {
    if (_role == apiRole) return;
    _role = apiRole;
    load();
  }

  /// Returns an error message, or null on success (list is refreshed).
  Future<String?> delete(String id) async {
    final r = await _delete(id);
    return r.fold((f) => f.message, (_) {
      refresh();
      return null;
    });
  }

  /// Returns (message, isError).
  Future<(String, bool)> resendLogin(String id) async {
    final r = await _resend(id);
    return r.fold((f) => (f.message, true), (m) => (m, false));
  }
}
