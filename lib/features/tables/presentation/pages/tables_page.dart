import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/table_entities.dart';
import '../table_access.dart';
import '../tables_cubit.dart';
import 'table_form_sheet.dart';

class TablesPage extends StatelessWidget {
  const TablesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branch = context.watch<BranchCubit>().state.selected;
    if (branch == null) return const Scaffold(body: SkeletonList());
    return BlocProvider(
      key: ValueKey(branch.id),
      create: (_) => sl<TablesCubit>(param1: branch.id)..load(),
      child: const _TablesView(),
    );
  }
}

class _TablesView extends StatelessWidget {
  const _TablesView();

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final manage = canManageTables(user);

    return BlocConsumer<TablesCubit, TablesState>(
      listenWhen: (p, c) => c.toast != null && p.toast != c.toast,
      listener: (c, s) => showAppSnack(c, s.toast!),
      builder: (context, s) {
        final cubit = context.read<TablesCubit>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Tables'),
            actions: const [BranchChip()],
          ),
          floatingActionButton: manage
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.white,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Add table'),
                  onPressed: () async {
                    final ok = await showTableSheet(
                      context,
                      branchId: cubit.branchId,
                    );
                    if (ok == true) cubit.load(silent: true);
                  },
                )
              : null,
          body: switch (s.status) {
            TablesStatus.loading => const _GridSkeleton(),
            TablesStatus.error => ErrorState(
              message: s.error ?? '',
              onRetry: cubit.load,
            ),
            TablesStatus.ready => Column(
              children: [
                _Summary(state: s),
                _Filters(state: s, onSelect: cubit.setFilter),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => cubit.load(silent: true),
                    child: s.visible.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: 360,
                                child: EmptyState(
                                  icon: LucideIcons.armchair,
                                  title: s.tables.isEmpty
                                      ? 'No tables yet'
                                      : 'No tables here',
                                  message: s.tables.isEmpty && manage
                                      ? 'Tap "Add table" to set up your floor.'
                                      : null,
                                ),
                              ),
                            ],
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.sm,
                              AppSpacing.lg,
                              96,
                            ),
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 200,
                                  mainAxisSpacing: AppSpacing.lg,
                                  crossAxisSpacing: AppSpacing.lg,
                                  childAspectRatio: 1.05,
                                ),
                            itemCount: s.visible.length,
                            itemBuilder: (_, i) => _TableTile(
                              table: s.visible[i],
                              busy: s.busyIds.contains(s.visible[i].id),
                              onTap: () =>
                                  _openDetail(context, s.visible[i], user),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          },
        );
      },
    );
  }

  void _openDetail(BuildContext context, DiningTable t, User? user) {
    final cubit = context.read<TablesCubit>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Table ${t.number}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  StatusPill(t.status.label, tone: statusTone(t.status)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${t.capacity} seats · ${t.location.label}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (t.status == TableStatus.occupied &&
                  canReleaseTables(user)) ...[
                NeuButton(
                  label: 'Release table',
                  icon: LucideIcons.lockOpen,
                  onPressed: () {
                    Navigator.pop(sheet);
                    _confirmRelease(context, cubit, t);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Release after the order is served. The kitchen ticket must be Served first.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (canManageTables(user)) ...[
                NeuButton(
                  label: 'Edit table',
                  icon: LucideIcons.pencil,
                  style: NeuButtonStyle.secondary,
                  onPressed: () async {
                    Navigator.pop(sheet);
                    final ok = await showTableSheet(
                      context,
                      branchId: cubit.branchId,
                      table: t,
                    );
                    if (ok == true) cubit.load(silent: true);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                NeuButton(
                  label: 'Delete table',
                  icon: LucideIcons.trash2,
                  style: NeuButtonStyle.secondary,
                  onPressed: () {
                    Navigator.pop(sheet);
                    _confirmDelete(context, cubit, t);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRelease(
    BuildContext context,
    TablesCubit cubit,
    DiningTable t,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Release ${t.number}?'),
        content: const Text('The table becomes available for new orders.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Release'),
          ),
        ],
      ),
    );
    if (ok == true) cubit.release(t);
  }

  Future<void> _confirmDelete(
    BuildContext context,
    TablesCubit cubit,
    DiningTable t,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete ${t.number}?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) cubit.delete(t);
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});
  final TablesState state;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.sm,
    ),
    child: Row(
      children: [
        for (final st in TableStatus.values) ...[
          Expanded(
            child: NeuContainer(
              depth: NeuDepth.raisedSm,
              radius: AppRadius.md,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Column(
                children: [
                  Text(
                    '${state.count(st)}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: statusColor(st),
                    ),
                  ),
                  Text(
                    st.label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (st != TableStatus.values.last)
            const SizedBox(width: AppSpacing.md),
        ],
      ],
    ),
  );
}

class _Filters extends StatelessWidget {
  const _Filters({required this.state, required this.onSelect});
  final TablesState state;
  final ValueChanged<TableLocation?> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, TableLocation? l) => Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: state.filter == l,
        showCheckmark: false,
        selectedColor: AppColors.brand,
        labelStyle: TextStyle(
          color: state.filter == l ? Colors.white : AppColors.ink,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => onSelect(l),
      ),
    );
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: [
          chip('All', null),
          for (final l in TableLocation.values) chip(l.label, l),
        ],
      ),
    );
  }
}

class _TableTile extends StatelessWidget {
  const _TableTile({
    required this.table,
    required this.onTap,
    required this.busy,
  });
  final DiningTable table;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(table.status);
    return Semantics(
      button: true,
      label:
          'Table ${table.number}, ${table.status.label}, ${table.capacity} seats',
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: NeuContainer(
          depth: table.status == TableStatus.occupied
              ? NeuDepth.inset
              : NeuDepth.raisedSm,
          radius: AppRadius.lg,
          borderColor: color.withValues(alpha: 0.55),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(LucideIcons.armchair, color: color, size: 26),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        table.number,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        '${table.capacity} seats · ${table.location.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StatusPill(
                        table.status.label,
                        tone: statusTone(table.status),
                      ),
                    ],
                  ),
                ],
              ),
              if (busy)
                const Positioned(
                  right: 0,
                  top: 0,
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) => GridView.count(
    physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 2,
    padding: const EdgeInsets.all(AppSpacing.lg),
    mainAxisSpacing: AppSpacing.lg,
    crossAxisSpacing: AppSpacing.lg,
    childAspectRatio: 1.05,
    children: List.generate(
      6,
      (_) => const SkeletonBox(radius: AppRadius.lg, height: 120),
    ),
  );
}
