import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/staff_member.dart';
import '../../domain/usecases/staff_usecases.dart';

class StaffOptionsState extends Equatable {
  const StaffOptionsState({
    this.loading = true,
    this.staff = const [],
    this.error,
  });
  final bool loading;
  final List<StaffMember> staff;
  final String? error;

  @override
  List<Object?> get props => [loading, staff, error];
}

/// All active staff of a branch, for pickers (shift/attendance forms).
class StaffOptionsCubit extends Cubit<StaffOptionsState> {
  StaffOptionsCubit(this._getAll, this.branchId)
    : super(const StaffOptionsState());
  final GetAllStaffUseCase _getAll;
  final String? branchId;

  Future<void> load() async {
    emit(const StaffOptionsState());
    final r = await _getAll(branchId: branchId);
    if (isClosed) return;
    r.fold(
      (f) => emit(StaffOptionsState(loading: false, error: f.message)),
      (s) => emit(StaffOptionsState(loading: false, staff: s)),
    );
  }
}
