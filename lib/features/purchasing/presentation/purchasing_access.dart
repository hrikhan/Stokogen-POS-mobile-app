import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/domain/entities/user.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../branch/presentation/branch_cubit.dart';

/// Role + subscription gating for the purchasing screens.
class PurchasingAccess {
  const PurchasingAccess({
    required this.canWrite,
    required this.canReceive,
    required this.readOnly,
  });

  /// Suppliers, purchase orders, payments, recipes.
  final bool canWrite;

  /// Goods received (also warehouse incharge).
  final bool canReceive;
  final bool readOnly;

  static PurchasingAccess of(BuildContext context) {
    final user = context.read<AuthBloc>().state.user!;
    final readOnly = user.isReadOnly;
    const writers = {
      UserRole.businessAdmin,
      UserRole.manager,
      UserRole.inventoryManager,
    };
    return PurchasingAccess(
      canWrite: writers.contains(user.role) && !readOnly,
      canReceive:
          (writers.contains(user.role) ||
              user.role == UserRole.warehouseIncharge) &&
          !readOnly,
      readOnly: readOnly,
    );
  }
}

String? selectedBranchId(BuildContext context) =>
    context.read<BranchCubit>().state.selected?.id;

String currencyCode(BuildContext context) =>
    context.read<BranchCubit>().state.selected?.currencyCode ?? '';
