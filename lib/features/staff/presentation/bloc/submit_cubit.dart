import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';

class SubmitState extends Equatable {
  const SubmitState({
    this.submitting = false,
    this.error,
    this.done = false,
    this.message,
  });
  final bool submitting;
  final String? error;
  final bool done;
  final String? message;

  @override
  List<Object?> get props => [submitting, error, done, message];
}

/// Runs one create/update call for a form page.
class SubmitCubit extends Cubit<SubmitState> {
  SubmitCubit() : super(const SubmitState());

  Future<void> run<T>(
    Future<Either<Failure, T>> Function() action, {
    String? successMessage,
  }) async {
    if (state.submitting) return;
    emit(const SubmitState(submitting: true));
    final r = await action();
    if (isClosed) return;
    r.fold(
      (f) => emit(SubmitState(error: f.message)),
      (_) => emit(SubmitState(done: true, message: successMessage)),
    );
  }

  void fail(String message) => emit(SubmitState(error: message));
}
