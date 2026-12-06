import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/revenue.dart';
import '../bloc/income_cubit.dart';
import '../format.dart';
import '../widgets/common.dart';
import '../widgets/paged_list.dart';

class IncomePage extends StatelessWidget {
  const IncomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<IncomeCubit>()..load(),
    child: const _IncomeView(),
  );
}

class _IncomeView extends StatelessWidget {
  const _IncomeView();

  Future<void> _pickRange(BuildContext context, IncomeCubit cubit) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange:
          cubit.state.customFrom != null && cubit.state.customTo != null
          ? DateTimeRange(
              start: cubit.state.customFrom!,
              end: cubit.state.customTo!,
            )
          : DateTimeRange(
              start: now.subtract(const Duration(days: 29)),
              end: now,
            ),
    );
    if (picked != null) {
      if (picked.duration.inDays > 730) {
        if (context.mounted) {
          showAppSnack(
            context,
            'Choose a range of at most 2 years.',
            error: true,
          );
        }
        return;
      }
      await cubit.setCustom(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<IncomeCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<IncomeCubit, IncomeState>(
          listenWhen: (p, c) => p.exported != c.exported && c.exported != null,
          listener: (context, s) => SharePlus.instance.share(
            ShareParams(
              files: [XFile(s.exported!.path)],
              text: 'StokoGen payments export',
            ),
          ),
        ),
        BlocListener<IncomeCubit, IncomeState>(
          listenWhen: (p, c) => p.notice != c.notice && c.notice != null,
          listener: (context, s) =>
              showAppSnack(context, s.notice!.message, error: s.notice!.error),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Income'),
          actions: [
            IconButton(
              tooltip: 'Payments ledger',
              icon: const Icon(LucideIcons.listChecks),
              onPressed: () => context.push('/sa/payments'),
            ),
            BlocBuilder<IncomeCubit, IncomeState>(
              buildWhen: (p, c) =>
                  p.exporting != c.exporting || p.summary != c.summary,
              builder: (context, s) => IconButton(
                tooltip: 'Export payments (CSV)',
                icon: s.exporting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.download),
                onPressed: s.summary == null || s.exporting
                    ? null
                    : cubit.exportCsv,
              ),
            ),
          ],
        ),
        body: BlocBuilder<IncomeCubit, IncomeState>(
          builder: (context, s) {
            return Column(
              children: [
                FilterChips<RangePreset>(
                  options: [for (final p in RangePreset.values) (p.label, p)],
                  selected: s.preset,
                  onSelected: (p) => p == RangePreset.custom
                      ? _pickRange(context, cubit)
                      : cubit.setPreset(p),
                ),
                Expanded(
                  child: switch (s.status) {
                    IncomeStatus.loading => const SkeletonList(
                      count: 5,
                      itemHeight: 110,
                    ),
                    IncomeStatus.error => ErrorState(
                      message: s.error ?? 'Could not load income.',
                      onRetry: cubit.load,
                    ),
                    IncomeStatus.success => RefreshIndicator(
                      onRefresh: () => cubit.load(silent: true),
                      child: _Content(summary: s.summary!),
                    ),
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.summary});
  final RevenueSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final sym = s.currencySymbol;
    final growth = s.growthPercent;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        NeuContainer(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Net income · ${formatDateOnly(s.dateFrom)} – ${formatDateOnly(s.dateTo)}',
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatMoney(s.net, sym),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  if (growth != null)
                    StatusPill(
                      '${growth >= 0 ? '+' : ''}${growth.toStringAsFixed(1)}% vs previous',
                      tone: growth >= 0 ? PillTone.success : PillTone.danger,
                      icon: growth >= 0
                          ? LucideIcons.trendingUp
                          : LucideIcons.trendingDown,
                    )
                  else
                    const StatusPill(
                      'No previous data',
                      icon: LucideIcons.minus,
                    ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Prev ${formatMoney(s.previousNet, sym)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        KpiGrid(
          tiles: [
            KpiTile(
              label: 'Gross received',
              value: formatMoney(s.gross, sym),
              icon: LucideIcons.arrowDownToLine,
              color: AppColors.success,
            ),
            KpiTile(
              label: 'Refunds',
              value: formatMoney(s.refunds, sym),
              icon: LucideIcons.undo2,
              color: AppColors.danger,
            ),
            KpiTile(
              label: 'Payments',
              value: '${s.paymentsCount}',
              icon: LucideIcons.receipt,
              hint: 'in this period',
            ),
            KpiTile(
              label: 'All-time net',
              value: formatCompact(s.allTimeNet, sym),
              icon: LucideIcons.landmark,
              color: AppColors.violet,
            ),
            KpiTile(
              label: 'MRR',
              value: formatMoney(s.mrr, sym),
              icon: LucideIcons.repeat,
              hint: 'monthly recurring',
            ),
            KpiTile(
              label: 'ARR',
              value: formatCompact(s.arr, sym),
              icon: LucideIcons.calendarRange,
              hint: 'MRR × 12',
            ),
            KpiTile(
              label: 'Paying businesses',
              value: '${s.payingBusinesses}',
              icon: LucideIcons.building2,
              color: AppColors.info,
            ),
            KpiTile(
              label: 'ARPA',
              value: formatMoney(s.arpa, sym),
              icon: LucideIcons.userRound,
              hint: 'per business',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Outstanding',
          icon: LucideIcons.hourglass,
          child: Column(
            children: [
              InfoRow(
                'Open invoices',
                '${s.outstandingInvoices} · ${formatMoney(s.outstandingAmount, sym)}',
                bold: true,
              ),
              InfoRow(
                'Overdue',
                '${s.overdueInvoices} · ${formatMoney(s.overdueAmount, sym)}',
                valueColor: s.overdueInvoices > 0 ? AppColors.dangerDark : null,
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Monthly net income',
          icon: LucideIcons.chartColumn,
          child: BarChartMini(
            labels: [
              for (final m in s.monthly) formatMonth(m.month).split(' ').first,
            ],
            values: [for (final m in s.monthly) toNumSafe(m.net)],
            symbol: sym,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'By plan',
          icon: LucideIcons.layers,
          child: AmountList(
            rows: [for (final r in s.byPlan) (r.label, r.net)],
            symbol: sym,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'By payment method',
          icon: LucideIcons.wallet,
          child: AmountList(
            rows: [for (final r in s.byMethod) (r.label, r.net)],
            symbol: sym,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Upcoming renewals',
          icon: LucideIcons.calendarClock,
          trailing: Text(
            '${s.renewalCount} · ${formatMoney(s.renewalExpected, sym)}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          child: s.renewals.isEmpty
              ? const Text(
                  'No renewals due in the next 30 days.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (final r in s.renewals)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          r.businessName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${r.planName} · ${r.billingCycle} · ends ${formatDate(r.endDate)}',
                        ),
                        trailing: Text(
                          formatMoney(r.expectedAmount, sym),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: () =>
                            context.push('/sa/businesses/${r.businessId}'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

double toNumSafe(String v) => double.tryParse(v) ?? 0;
