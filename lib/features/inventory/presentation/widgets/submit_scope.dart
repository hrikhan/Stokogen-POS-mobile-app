import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../shared/design_system/design_system.dart';
import '../bloc/submit_cubit.dart';

typedef SubmitFn =
    void Function(Future<Either<Failure, Object?>> Function() action);

/// Wraps a form: provides a [SubmitCubit], pops `true` on success and shows
/// the server's message on failure.
class SubmitScope extends StatelessWidget {
  const SubmitScope({
    super.key,
    required this.builder,
    this.popOnSuccess = true,
    this.onSuccess,
  });

  final Widget Function(BuildContext context, bool submitting, SubmitFn submit)
  builder;
  final bool popOnSuccess;
  final VoidCallback? onSuccess;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubmitCubit(),
      child: BlocConsumer<SubmitCubit, SubmitState>(
        listener: (context, s) {
          if (s.status == SubmitStatus.success) {
            onSuccess?.call();
            if (popOnSuccess) Navigator.of(context).pop(true);
          } else if (s.status == SubmitStatus.failure) {
            showAppSnack(context, s.message ?? 'Could not save.', error: true);
          }
        },
        builder: (context, s) => builder(
          context,
          s.status == SubmitStatus.submitting,
          (action) => context.read<SubmitCubit>().run(action),
        ),
      ),
    );
  }
}
