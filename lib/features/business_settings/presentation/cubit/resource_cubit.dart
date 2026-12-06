import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';

enum ResourceStatus { loading, ready, error }

class ResourceState<T> extends Equatable {
  const ResourceState({
    this.status = ResourceStatus.loading,
    this.data,
    this.error,
    this.saving = false,
    this.notice,
  });

  final ResourceStatus status;
  final T? data;

  /// Load error (status == error) or last save error.
  final String? error;
  final bool saving;

  /// One-shot success message, consumed by a BlocListener.
  final String? notice;

  ResourceState<T> copyWith({
    ResourceStatus? status,
    T? data,
    String? error,
    bool? saving,
    String? notice,
    bool clearError = false,
  }) => ResourceState<T>(
    status: status ?? this.status,
    data: data ?? this.data,
    error: clearError ? null : (error ?? this.error),
    saving: saving ?? this.saving,
    notice: notice,
  );

  @override
  List<Object?> get props => [status, data, error, saving, notice];
}

/// Load-one-object + save pattern (business profile, loyalty settings).
class ResourceCubit<T> extends Cubit<ResourceState<T>> {
  ResourceCubit(this._load) : super(const ResourceState());

  final Future<Either<Failure, T>> Function() _load;

  Future<void> load() async {
    emit(
      state.copyWith(
        status: state.data == null
            ? ResourceStatus.loading
            : ResourceStatus.ready,
        clearError: true,
      ),
    );
    final r = await _load();
    if (isClosed) return;
    r.fold(
      (f) => emit(
        state.data == null
            ? state.copyWith(status: ResourceStatus.error, error: f.message)
            : state.copyWith(status: ResourceStatus.ready, error: f.message),
      ),
      (d) => emit(ResourceState<T>(status: ResourceStatus.ready, data: d)),
    );
  }

  /// Runs a save call; returns true on success.
  Future<bool> save(
    Future<Either<Failure, T>> Function() run, {
    String notice = 'Saved',
  }) async {
    emit(state.copyWith(saving: true, clearError: true));
    final r = await run();
    if (isClosed) return false;
    return r.fold(
      (f) {
        emit(state.copyWith(saving: false, error: f.message));
        return false;
      },
      (d) {
        emit(
          ResourceState<T>(
            status: ResourceStatus.ready,
            data: d,
            notice: notice,
          ),
        );
        return true;
      },
    );
  }
}
