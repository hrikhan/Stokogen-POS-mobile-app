import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../bloc/lookup_cubit.dart';
import 'inventory_access.dart';

extension InventoryContext on BuildContext {
  InventoryAccess get access => InventoryAccess(read<AuthBloc>().state.user!);
  String? get branchId => read<BranchCubit>().state.selected?.id;
  String get currency => read<BranchCubit>().state.selected?.currencyCode ?? '';
}

/// Runs a write action from the UI, shows the server's error on failure.
Future<bool> runAction(
  BuildContext context,
  Future<Either<Failure, Object?>> Function() action, {
  String? success,
}) async {
  final r = await action();
  if (!context.mounted) return false;
  return r.fold(
    (f) {
      showAppSnack(context, f.message, error: true);
      return false;
    },
    (_) {
      if (success != null) showAppSnack(context, success);
      return true;
    },
  );
}

/// Opens a form only when reference data is ready.
bool ensureLookupReady(BuildContext context, LookupState s) {
  if (s.status == LookupStatus.ready) return true;
  showAppSnack(
    context,
    s.status == LookupStatus.error
        ? (s.error ?? 'Could not load data.')
        : 'Still loading, try again in a moment.',
    error: s.status == LookupStatus.error,
  );
  return false;
}

class InvScaffold extends StatelessWidget {
  const InvScaffold({
    super.key,
    required this.title,
    required this.body,
    this.fab,
    this.actions,
    this.bottom,
    this.showBranch = true,
  });
  final String title;
  final Widget body;
  final Widget? fab;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool showBranch;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      bottom: bottom,
      actions: [...?actions, if (showBranch) const _BranchSlot()],
    ),
    floatingActionButton: fab,
    body: body,
  );
}

class _BranchSlot extends StatelessWidget {
  const _BranchSlot();
  @override
  Widget build(BuildContext context) => BlocBuilder<BranchCubit, BranchState>(
    builder: (context, s) => s.selected == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: StatusPill(s.selected!.name, tone: PillTone.info),
            ),
          ),
  );
}
