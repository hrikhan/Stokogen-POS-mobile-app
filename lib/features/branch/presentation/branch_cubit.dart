import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/branch.dart';
import '../domain/branch_repository.dart';

enum BranchStatus { initial, loading, ready, empty, error }

class BranchState extends Equatable {
  const BranchState({
    this.status = BranchStatus.initial,
    this.branches = const [],
    this.selected,
    this.error,
  });
  final BranchStatus status;
  final List<Branch> branches;
  final Branch? selected;
  final String? error;

  @override
  List<Object?> get props => [status, branches, selected, error];
}

/// App-wide selected branch. Other features read `selected?.id`
/// and rebuild/refetch when it changes.
class BranchCubit extends Cubit<BranchState> {
  BranchCubit(this._repo) : super(const BranchState());
  final BranchRepository _repo;
  static const _key = 'selected_branch_id';

  /// [preferredId] = the staff member's own branch (`user.branch_id`).
  Future<void> load({String? preferredId}) async {
    emit(const BranchState(status: BranchStatus.loading));
    final r = await _repo.getBranches();
    final prefs = await SharedPreferences.getInstance();
    r.fold(
      (f) => emit(BranchState(status: BranchStatus.error, error: f.message)),
      (list) {
        if (list.isEmpty) {
          emit(const BranchState(status: BranchStatus.empty));
          return;
        }
        final saved = prefs.getString(_key);
        final pick =
            list.where((b) => b.id == preferredId).firstOrNull ??
            list.where((b) => b.id == saved).firstOrNull ??
            list.first;
        emit(
          BranchState(
            status: BranchStatus.ready,
            branches: list,
            selected: pick,
          ),
        );
      },
    );
  }

  Future<void> select(Branch b) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, b.id);
    emit(
      BranchState(
        status: BranchStatus.ready,
        branches: state.branches,
        selected: b,
      ),
    );
  }

  void clear() => emit(const BranchState());
}
