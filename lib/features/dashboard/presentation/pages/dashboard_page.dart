import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/realtime/realtime_service.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../../reports/domain/usecases/report_usecases.dart';
import '../../../reports/presentation/widgets/bar_chart.dart';
import '../../../reports/presentation/widgets/money.dart';
import '../../../reports/presentation/widgets/range_chips.dart';
import '../../../reports/presentation/widgets/stat_widgets.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/usecases/get_dashboard.dart';
import '../cubit/dashboard_cubit.dart';

/// Bottom-nav destination `dashboard` (business admin, manager).
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branchId = context.read<BranchCubit>().state.selected?.id;
    if (branchId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dashboard')),
        body: const EmptyState(
          title: 'No branch selected',
          message: 'Select a branch to see the dashboard.',
        ),
      );
    }
    return BlocProvider(
      create: (_) => DashboardCubit(
        branchId: branchId,
        getDashboard: sl<GetDashboard>(),
        getSales: sl<GetSalesReport>(),
      )..load(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatefulWidget {
  const _DashboardView();

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<void>? _reconnect;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    final rt = sl<RealtimeService>();
    // Events only say "something changed": debounce, then refetch.
    _events = rt.events
        .where(
          (e) => e.of('order') || e.of('kitchen_ticket') || e.of('reservation'),
        )
        .listen((_) => _scheduleRefetch());
    _reconnect = rt.reconnected.listen((_) => _scheduleRefetch());
  }

  void _scheduleRefetch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) context.read<DashboardCubit>().load();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _events?.cancel();
    _reconnect?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: const [BranchChip()],
      ),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, s) {
          switch (s.status) {
            case DashboardStatus.loading:
              return const SkeletonList(count: 5, itemHeight: 110);
            case DashboardStatus.error:
              return ErrorState(
                message: s.error ?? 'Could not load the dashboard.',
                onRetry: cubit.load,
              );
            case DashboardStatus.success:
              return RefreshIndicator(
                onRefresh: cubit.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  children: [
                    if (s.refreshing)
                      const LinearProgressIndicator(minHeight: 2),
                    if (s.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Text(
                          s.error!,
                          style: const TextStyle(color: AppColors.dangerDark),
                        ),
                      ),
                    _Kpis(summary: s.summary!),
                    const SectionTitle('Right now'),
                    _LiveRow(summary: s.summary!),
                    SectionTitle('Sales trend'),
                    ..._sales(context, s, cubit),
                    if (s.summary!.topItems.isNotEmpty) ...[
                      const SectionTitle('Top items today'),
                      _TopItems(
                        items: s.summary!.topItems,
                        currency: s.summary!.currency.symbol,
                      ),
                    ],
                  ],
                ),
              );
          }
        },
      ),
    );
  }

  List<Widget> _sales(
    BuildContext context,
    DashboardState s,
    DashboardCubit cubit,
  ) {
    final cur = s.summary!.currency.symbol;
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: RangeChips(
                  range: s.range,
                  showToday: false,
                  onChanged: cubit.setRange,
                ),
              ),
            ),
          ],
        ),
      ),
      NeuContainer(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: s.salesLoading
            ? const SizedBox(
                height: 190,
                child: Center(child: CircularProgressIndicator()),
              )
            : s.salesError != null && s.sales == null
            ? Text(
                s.salesError!,
                style: const TextStyle(color: AppColors.dangerDark),
              )
            : _SalesChart(state: s, currency: cur),
      ),
    ];
  }
}

class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.state, required this.currency});
  final DashboardState state;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final sales = state.sales;
    if (sales == null || sales.isEmpty) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'No sales in this period',
            style: TextStyle(color: AppColors.muted),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Money.format(sales.summary.netSales, currency),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        Text(
          '${sales.summary.orders} orders · ${state.range.days} days',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: AppSpacing.lg),
        SimpleBarChart(
          data: [
            for (final p in sales.series)
              BarDatum(
                p.period.length >= 10 ? p.period.substring(5) : p.period,
                Money.value(p.netSales),
              ),
          ],
          valueFormatter: (v) => Money.format('$v', currency),
        ),
      ],
    );
  }
}

/// Two KPI cards of equal height.
class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _Kpis extends StatelessWidget {
  const _Kpis({required this.summary});
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final cur = summary.currency.symbol;
    final today = Money.value(summary.today.netSales);
    final yest = Money.value(summary.yesterdayNetSales);
    Widget? delta;
    if (yest > 0) {
      final pct = (today - yest) / yest * 100;
      final up = pct >= 0;
      delta = Row(
        children: [
          Icon(
            up ? LucideIcons.trendingUp : LucideIcons.trendingDown,
            size: 14,
            color: up ? AppColors.successDark : AppColors.dangerDark,
          ),
          const SizedBox(width: 4),
          Text(
            '${up ? '+' : ''}${pct.toStringAsFixed(0)}% vs yesterday',
            style: TextStyle(
              fontSize: 11,
              color: up ? AppColors.successDark : AppColors.dangerDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        _KpiRow(
          children: [
            Expanded(
              child: KpiCard(
                label: "Today's sales",
                value: Money.format(summary.today.netSales, cur),
                icon: LucideIcons.banknote,
                footer: delta,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                label: 'Orders today',
                value: '${summary.today.orders}',
                icon: LucideIcons.receipt,
                accent: AppColors.violet,
                footer: Text(
                  'Avg ${Money.format(summary.today.averageOrderValue, cur, compact: true)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _KpiRow(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Collected',
                value: Money.format(summary.today.collected, cur),
                icon: LucideIcons.circleCheck,
                accent: AppColors.success,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                label: 'Open orders',
                value: '${summary.openOrders}',
                icon: LucideIcons.clockAlert,
                accent: AppColors.warning,
                footer: Text(
                  '${Money.format(summary.openOrdersDue, cur, compact: true)} due',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.warningDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LiveRow extends StatelessWidget {
  const _LiveRow({required this.summary});
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = summary.tables;
    final k = summary.kitchen;
    final r = summary.reservations;
    final occ = t.total == 0 ? 0.0 : (t.occupied + t.reserved) / t.total;
    return NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.armchair,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('Tables', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text(
                '${t.occupied} occupied · ${t.reserved} reserved · ${t.available} free',
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: occ,
              backgroundColor: AppColors.line,
              color: AppColors.brand,
            ),
          ),
          const Divider(height: 28),
          Row(
            children: [
              const Icon(LucideIcons.chefHat, size: 18, color: AppColors.brand),
              const SizedBox(width: AppSpacing.sm),
              Text('Kitchen', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              StatusPill(
                '${k.newTickets} new',
                tone: k.newTickets > 0 ? PillTone.danger : PillTone.neutral,
              ),
              StatusPill('${k.accepted} accepted', tone: PillTone.info),
              StatusPill('${k.inProgress} cooking', tone: PillTone.warning),
              StatusPill('${k.ready} ready', tone: PillTone.success),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              const Icon(
                LucideIcons.calendarClock,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Reservations today',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                '${r.total}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              StatusPill('${r.upcoming} upcoming', tone: PillTone.info),
              StatusPill('${r.seated} seated', tone: PillTone.success),
              if (r.noShow > 0)
                StatusPill('${r.noShow} no-show', tone: PillTone.danger),
            ],
          ),
          if (summary.lowStockCount > 0) ...[
            const Divider(height: 28),
            Row(
              children: [
                const Icon(
                  LucideIcons.triangleAlert,
                  size: 18,
                  color: AppColors.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${summary.lowStockCount} ingredients are low on stock',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TopItems extends StatelessWidget {
  const _TopItems({required this.items, required this.currency});
  final List<DashboardTopItem> items;
  final String currency;

  @override
  Widget build(BuildContext context) => NeuContainer(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    items[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  '×${items[i].quantity}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  Money.format(items[i].revenue, currency),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
