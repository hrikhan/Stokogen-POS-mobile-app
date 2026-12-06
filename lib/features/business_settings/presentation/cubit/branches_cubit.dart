import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/business_entities.dart';
import '../../domain/usecases/settings_usecases.dart';

enum BranchesStatus { loading, ready, empty, error }

class BranchesState extends Equatable {
  const BranchesState({
    this.status = BranchesStatus.loading,
    this.branches = const [],
    this.error,
    this.saving = false,
    this.notice,
  });

  final BranchesStatus status;
  final List<BranchDetail> branches;
  final String? error;
  final bool saving;
  final String? notice;

  BranchesState copyWith({
    BranchesStatus? status,
    List<BranchDetail>? branches,
    String? error,
    bool? saving,
    String? notice,
    bool clearError = false,
  }) => BranchesState(
    status: status ?? this.status,
    branches: branches ?? this.branches,
    error: clearError ? null : (error ?? this.error),
    saving: saving ?? this.saving,
    notice: notice,
  );

  @override
  List<Object?> get props => [status, branches, error, saving, notice];
}

class BranchesCubit extends Cubit<BranchesState> {
  BranchesCubit({
    required ListBranchesAdmin list,
    required CreateBranch create,
    required UpdateBranch update,
    required DeleteBranch delete,
    this.onChanged,
  }) : _list = list,
       _create = create,
       _update = update,
       _delete = delete,
       super(const BranchesState());

  final ListBranchesAdmin _list;
  final CreateBranch _create;
  final UpdateBranch _update;
  final DeleteBranch _delete;

  /// Called after any successful change so the app-wide branch picker refreshes.
  final void Function()? onChanged;

  Future<void> load() async {
    if (state.branches.isEmpty) {
      emit(state.copyWith(status: BranchesStatus.loading, clearError: true));
    }
    final r = await _list();
    if (isClosed) return;
    r.fold(
      (f) => emit(
        state.branches.isEmpty
            ? state.copyWith(status: BranchesStatus.error, error: f.message)
            : state.copyWith(error: f.message),
      ),
      (list) => emit(
        BranchesState(
          status: list.isEmpty ? BranchesStatus.empty : BranchesStatus.ready,
          branches: list,
        ),
      ),
    );
  }

  /// [id] null = create. Returns true on success.
  Future<bool> save(String? id, BranchInput input) async {
    emit(state.copyWith(saving: true, clearError: true));
    final r = id == null ? await _create(input) : await _update(id, input);
    if (isClosed) return false;
    final ok = r.isRight();
    r.fold(
      (f) => emit(state.copyWith(saving: false, error: f.message)),
      (_) {},
    );
    if (ok) {
      emit(
        state.copyWith(
          saving: false,
          notice: id == null ? 'Branch created' : 'Branch updated',
        ),
      );
      onChanged?.call();
      await load();
    }
    return ok;
  }

  Future<bool> delete(String id) async {
    emit(state.copyWith(saving: true, clearError: true));
    final r = await _delete(id);
    if (isClosed) return false;
    final ok = r.isRight();
    r.fold(
      (f) => emit(state.copyWith(saving: false, error: f.message)),
      (_) {},
    );
    if (ok) {
      emit(state.copyWith(saving: false, notice: 'Branch deleted'));
      onChanged?.call();
      await load();
    }
    return ok;
  }
}
