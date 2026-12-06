import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/entities/report_entities.dart';
import '../../domain/usecases/report_usecases.dart';
import '../cubit/report_cubit.dart';
import '../widgets/report_views.dart';

enum ReportKind { sales, payments, topItems, inventory, purchases }

extension on ReportKind {
  String get label => switch (this) {
    ReportKind.sales => 'Sales',
    ReportKind.payments => 'Payments',
    ReportKind.topItems => 'Top items',
    ReportKind.inventory => 'Inventory',
    ReportKind.purchases => 'Purchases',
  };
}

/// Bottom-nav destination `reports` (business admin).
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  ReportKind _kind = ReportKind.sales;
  final Map<ReportKind, Cubit<Object?>> _cubits = {};
  late final String? _branchId = context.read<BranchCubit>().state.selected?.id;

  @override
  void dispose() {
    for (final c in _cubits.values) {
      c.close();
    }
    super.dispose();
  }

  Widget _body(String branchId) {
    switch (_kind) {
      case ReportKind.sales:
        return _scoped<SalesReport>(
          () => ReportCubit<SalesReport>(
            loader: (r) => sl<GetSalesReport>()(branchId: branchId, range: r),
            isEmpty: (d) => d.isEmpty,
          ),
          const SalesReportView(),
        );
      case ReportKind.payments:
        return _scoped<PaymentsReport>(
          () => ReportCubit<PaymentsReport>(
            loader: (r) =>
                sl<GetPaymentsReport>()(branchId: branchId, range: r),
            isEmpty: (d) => d.isEmpty,
          ),
          const PaymentsReportView(),
        );
      case ReportKind.topItems:
        return _scoped<TopItemsReport>(
          () => ReportCubit<TopItemsReport>(
            loader: (r) =>
                sl<GetTopItemsReport>()(branchId: branchId, range: r),
            isEmpty: (d) => d.isEmpty,
          ),
          const TopItemsReportView(),
        );
      case ReportKind.inventory:
        return _scoped<InventoryReport>(
          () => ReportCubit<InventoryReport>(
            loader: (r) =>
                sl<GetInventoryReport>()(branchId: branchId, range: r),
            isEmpty: (d) => d.isEmpty,
          ),
          const InventoryReportView(),
        );
      case ReportKind.purchases:
        return _scoped<PurchasesReport>(
          () => ReportCubit<PurchasesReport>(
            loader: (r) =>
                sl<GetPurchasesReport>()(branchId: branchId, range: r),
            isEmpty: (d) => d.isEmpty,
          ),
          const PurchasesReportView(),
        );
    }
  }

  /// One cached cubit per report so switching tabs does not refetch.
  Widget _scoped<T>(ReportCubit<T> Function() create, Widget child) {
    final cubit = (_cubits[_kind] ??= create()..load()) as ReportCubit<T>;
    return BlocProvider<ReportCubit<T>>.value(value: cubit, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final branchId = _branchId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: const [BranchChip()],
      ),
      body: branchId == null
          ? const EmptyState(
              title: 'No branch selected',
              message: 'Select a branch to see reports.',
            )
          : Column(
              children: [
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    itemCount: ReportKind.values.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (_, i) {
                      final k = ReportKind.values[i];
                      return ChoiceChip(
                        label: Text(k.label),
                        selected: k == _kind,
                        onSelected: (_) => setState(() => _kind = k),
                      );
                    },
                  ),
                ),
                Expanded(child: _body(branchId)),
              ],
            ),
    );
  }
}
