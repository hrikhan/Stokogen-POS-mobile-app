import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';

enum SubmitStatus { idle, submitting, success, failure }

class SubmitState extends Equatable {
  const SubmitState([this.status = SubmitStatus.idle, this.message]);
  final SubmitStatus status;
  final String? message;
  @override
  List<Object?> get props => [status, message];
}

/// Runs one write action (create/update/delete) and reports the outcome.
class SubmitCubit extends Cubit<SubmitState> {
  SubmitCubit() : super(const SubmitState());

  Future<void> run(Future<Either<Failure, Object?>> Function() action) async {
    if (state.status == SubmitStatus.submitting) return;
    emit(const SubmitState(SubmitStatus.submitting));
    final r = await action();
    if (isClosed) return;
    r.fold(
      (f) => emit(SubmitState(SubmitStatus.failure, f.message)),
      (_) => emit(const SubmitState(SubmitStatus.success)),
    );
  }

  void reset() => emit(const SubmitState());
}
