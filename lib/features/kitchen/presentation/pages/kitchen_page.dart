import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/entities/kitchen_entities.dart';
import '../bloc/kitchen_bloc.dart';
import '../widgets/ticket_card.dart';

/// Bottom-nav root for [AppDestination.kitchen].
class KitchenPage extends StatelessWidget {
  const KitchenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.select((BranchCubit b) => b.state.selected?.id);
    if (branchId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kitchen')),
        body: const EmptyState(
          title: 'Select a branch',
          message: 'Choose a branch to see its kitchen tickets.',
        ),
      );
    }
    return BlocProvider(
      key: ValueKey(branchId),
      create: (_) => sl<KitchenBloc>()..add(KitchenStarted(branchId)),
      child: const _KitchenView(),
    );
  }
}

const _tabs = <(String, List<TicketStatus>)>[
  ('New', [TicketStatus.newTicket]),
  ('Accepted', [TicketStatus.accepted]),
  ('Cooking', [TicketStatus.inProgress]),
  ('Ready', [TicketStatus.ready]),
  ('Done', [TicketStatus.served, TicketStatus.cancelled]),
];

class _KitchenView extends StatelessWidget {
  const _KitchenView();
  @override
  Widget build(BuildContext context) {
    return BlocListener<KitchenBloc, KitchenState>(
      listenWhen: (p, c) => c.alertSeq != p.alertSeq,
      // New ticket arrived live: sound + haptic.
      listener: (_, _) {
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
      },
      child: BlocConsumer<KitchenBloc, KitchenState>(
        listenWhen: (p, c) => c.message != null && c.message != p.message,
        listener: (context, s) {
          showAppSnack(context, s.message!, error: s.messageIsError);
          context.read<KitchenBloc>().add(const KitchenMessageShown());
        },
        builder: (context, s) {
          return DefaultTabController(
            length: _tabs.length,
            child: Scaffold(
              appBar: AppBar(
                title: const Text('Kitchen'),
                actions: const [BranchChip()],
                bottom: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    for (final t in _tabs)
                      Tab(
                        child: Row(
                          children: [
                            Text(t.$1),
                            if (s.status == KitchenStatus.success ||
                                s.status == KitchenStatus.empty) ...[
                              const SizedBox(width: 6),
                              _Count(
                                t.$2.fold(
                                  0,
                                  (n, st) => n + s.byStatus(st).length,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              body: switch (s.status) {
                KitchenStatus.loading => const SkeletonList(
                  count: 3,
                  itemHeight: 220,
                ),
                KitchenStatus.error => ErrorState(
                  message: s.error ?? 'Could not load tickets.',
                  onRetry: () => context.read<KitchenBloc>().add(
                    const KitchenRefreshed(silent: false),
                  ),
                ),
                _ => Column(
                  children: [
                    if (s.stats != null) _StatsStrip(stats: s.stats!),
                    Expanded(
                      child: TabBarView(
                        children: [
                          for (final t in _tabs) _TicketList(statuses: t.$2),
                        ],
                      ),
                    ),
                  ],
                ),
              },
            ),
          );
        },
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.n);
  final int n;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
    decoration: BoxDecoration(
      color: n > 0 ? AppColors.brand : AppColors.lineStrong,
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    child: Text(
      '$n',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: n > 0 ? Colors.white : AppColors.inkSoft,
      ),
    ),
  );
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.stats});
  final KitchenStats stats;

  @override
  Widget build(BuildContext context) {
    final avg = stats.avgPrepSeconds <= 0
        ? '—'
        : '${(stats.avgPrepSeconds / 60).round()}m';
    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        children: [
          _Chip(LucideIcons.timer, 'Avg prep', avg, PillTone.info),
          _Chip(
            LucideIcons.clockAlert,
            'Delayed',
            '${stats.delayed}',
            stats.delayed > 0 ? PillTone.danger : PillTone.neutral,
          ),
          _Chip(
            LucideIcons.badgeCheck,
            'Served',
            '${stats.served}',
            PillTone.success,
          ),
          _Chip(
            LucideIcons.circleX,
            'Cancelled',
            '${stats.cancelled}',
            PillTone.neutral,
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.label, this.value, this.tone);
  final IconData icon;
  final String label;
  final String value;
  final PillTone tone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.sm),
    child: Center(
      child: StatusPill('$label  $value', tone: tone, icon: icon),
    ),
  );
}

class _TicketList extends StatelessWidget {
  const _TicketList({required this.statuses});
  final List<TicketStatus> statuses;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<KitchenBloc>().state;
    final bloc = context.read<KitchenBloc>();
    final user = context.select((AuthBloc b) => b.state.user);
    final tickets = s.tickets
        .where((t) => statuses.contains(t.status))
        .toList();

    Future<void> refresh() async {
      bloc.add(const KitchenRefreshed());
      await bloc.stream.firstWhere((x) => !x.refreshing);
    }

    if (tickets.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: LayoutBuilder(
          builder: (_, c) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: c.maxHeight,
              child: const EmptyState(
                icon: LucideIcons.chefHat,
                title: 'No tickets here',
                message: 'New orders appear automatically.',
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: tickets.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
        itemBuilder: (context, i) {
          final t = tickets[i];
          return TicketCard(
            key: ValueKey(t.id),
            ticket: t,
            busy: s.busyIds.contains(t.id),
            readOnly: user?.isReadOnly ?? false,
            myStaffId: user?.staffId,
            onAction: (a) => _onAction(context, t, a),
            onItemAction: (item, a) => _onItemAction(context, item, a),
            onPriority: () => _pickPriority(context, t),
            onAssignToggle: () {
              final mine = t.activeAssignments.any(
                (x) => x.staffId == user?.staffId,
              );
              bloc.add(
                KitchenAssignToggled(t.id, user!.staffId!, assign: !mine),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    KitchenTicket t,
    TicketAction a,
  ) async {
    final bloc = context.read<KitchenBloc>();
    if (a == TicketAction.cancel) {
      final note = await _confirmCancel(
        context,
        'Cancel ticket ${t.ticketNumber}?',
        'The order will be cancelled in the kitchen.',
      );
      if (note == null) return;
      bloc.add(KitchenTicketActed(t.id, a, note: note));
      return;
    }
    HapticFeedback.mediumImpact();
    bloc.add(KitchenTicketActed(t.id, a));
  }

  Future<void> _onItemAction(
    BuildContext context,
    KitchenItem item,
    ItemAction a,
  ) async {
    final bloc = context.read<KitchenBloc>();
    if (a == ItemAction.cancel) {
      final note = await _confirmCancel(
        context,
        'Cancel ${item.name}?',
        'Its ingredients will be returned to stock.',
      );
      if (note == null) return;
      bloc.add(KitchenItemActed(item.id, a, note: note));
      return;
    }
    HapticFeedback.selectionClick();
    bloc.add(KitchenItemActed(item.id, a));
  }

  /// Returns the (possibly empty) note, or null if the user backed out.
  Future<String?> _confirmCancel(
    BuildContext context,
    String title,
    String body,
  ) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(body),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(labelText: 'Reason (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.dangerDark),
            child: const Text('Cancel it'),
          ),
        ],
      ),
    );
    final note = ctrl.text;
    ctrl.dispose();
    return ok == true ? note : null;
  }

  Future<void> _pickPriority(BuildContext context, KitchenTicket t) async {
    final bloc = context.read<KitchenBloc>();
    final p = await showModalBottomSheet<TicketPriority>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final pr in TicketPriority.values)
              ListTile(
                leading: const Icon(LucideIcons.flag),
                title: Text(pr.label),
                trailing: pr == t.priority
                    ? const Icon(LucideIcons.check, color: AppColors.brand)
                    : null,
                onTap: () => Navigator.pop(c, pr),
              ),
          ],
        ),
      ),
    );
    if (p != null && p != t.priority) bloc.add(KitchenPriorityChanged(t.id, p));
  }
}
