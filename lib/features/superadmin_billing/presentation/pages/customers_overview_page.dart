import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/overview.dart';
import '../bloc/overview_cubit.dart';
import '../format.dart';
import '../widgets/common.dart';

class CustomersOverviewPage extends StatelessWidget {
  const CustomersOverviewPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<OverviewCubit>()..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: BlocBuilder<OverviewCubit, OverviewState>(
        builder: (context, s) => switch (s.status) {
          OverviewStatus.loading => const SkeletonList(
            count: 5,
            itemHeight: 110,
          ),
          OverviewStatus.error => ErrorState(
            message: s.error ?? 'Could not load overview.',
            onRetry: context.read<OverviewCubit>().load,
          ),
          OverviewStatus.success => RefreshIndicator(
            onRefresh: () => context.read<OverviewCubit>().load(silent: true),
            child: _Content(d: s.data!),
          ),
        },
      ),
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.d});
  final OverviewSummary d;

  @override
  Widget build(BuildContext context) {
    final c = d.counts;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        Text(
          '${formatDateOnly(d.dateFrom)} – ${formatDateOnly(d.dateTo)}',
          style: const TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: AppSpacing.md),
        SectionCard(
          title: 'Businesses · ${c.total}',
          icon: LucideIcons.building2,
          child: KpiGrid(
            tiles: [
              KpiTile(
                label: 'Active paid',
                value: '${c.activePaid}',
                icon: LucideIcons.badgeCheck,
                color: AppColors.success,
              ),
              KpiTile(
                label: 'On trial',
                value: '${c.trial}',
                icon: LucideIcons.flaskConical,
                color: AppColors.info,
              ),
              KpiTile(
                label: 'In grace',
                value: '${c.grace}',
                icon: LucideIcons.clockAlert,
                color: AppColors.warning,
              ),
              KpiTile(
                label: 'Expired',
                value: '${c.expired}',
                icon: LucideIcons.lock,
                color: AppColors.danger,
              ),
              KpiTile(
                label: 'Suspended',
                value: '${c.suspended}',
                icon: LucideIcons.ban,
                color: AppColors.dangerDark,
              ),
              KpiTile(
                label: 'No subscription',
                value: '${c.noSubscription}',
                icon: LucideIcons.circleDashed,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Sign-ups',
          icon: LucideIcons.userPlus,
          trailing: Text(
            '${d.signupsInPeriod} in period',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          child: BarChartMini(
            labels: [
              for (final m in d.signupsMonthly)
                formatMonth(m.key).split(' ').first,
            ],
            values: [for (final m in d.signupsMonthly) m.value.toDouble()],
            symbol: '',
            money: false,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Trials & churn',
          icon: LucideIcons.activity,
          child: Column(
            children: [
              InfoRow('Trials started', '${d.trialsStarted}'),
              InfoRow('Converted to paid', '${d.trialsConverted}'),
              InfoRow('Still running', '${d.trialsRunning}'),
              InfoRow(
                'Trial conversion',
                percent(d.trialConversionRate),
                bold: true,
              ),
              const Divider(height: AppSpacing.xl),
              InfoRow('Paying at period start', '${d.payingAtStart}'),
              InfoRow(
                'Churned',
                '${d.churned}',
                valueColor: d.churned > 0 ? AppColors.dangerDark : null,
              ),
              InfoRow('Churned MRR', formatMoney(d.churnedMrr)),
              InfoRow('Churn rate', percent(d.churnRate), bold: true),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Plan movements',
          icon: LucideIcons.arrowUpDown,
          child: Column(
            children: [
              InfoRow('New', '${d.moveNew}'),
              InfoRow('Renewals', '${d.moveRenewals}'),
              InfoRow(
                'Upgrades',
                '${d.moveUpgrades}',
                valueColor: AppColors.successDark,
              ),
              InfoRow(
                'Downgrades',
                '${d.moveDowngrades}',
                valueColor: AppColors.warningDark,
              ),
              InfoRow('Switches', '${d.moveSwitches}'),
              InfoRow('Expansion MRR', formatMoney(d.expansionMrr)),
              InfoRow('Contraction MRR', formatMoney(d.contractionMrr)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Plan distribution',
          icon: LucideIcons.layers,
          child: d.planMix.isEmpty
              ? const Text(
                  'No plans in use yet.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (final p in d.planMix)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${p.planName} · ${p.cycle}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Wrap(
                          spacing: 6,
                          children: [
                            StatusPill(
                              '${p.paying} paying',
                              tone: PillTone.success,
                            ),
                            StatusPill('${p.trial} trial', tone: PillTone.info),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _RiskSection(
          title: 'Plans ending within 7 days',
          icon: LucideIcons.hourglass,
          rows: d.expiringSoon,
          dateLabel: 'ends',
        ),
        const SizedBox(height: AppSpacing.lg),
        _RiskSection(
          title: 'In grace period',
          icon: LucideIcons.clockAlert,
          rows: d.inGrace,
          dateLabel: 'grace ends',
        ),
        const SizedBox(height: AppSpacing.lg),
        _RiskSection(
          title: 'No orders in ${d.inactiveDays} days',
          icon: LucideIcons.moon,
          rows: d.inactive,
          dateLabel: 'last order',
          emptyDateText: 'never ordered',
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Upsell · using 80%+ of a limit',
          icon: LucideIcons.rocket,
          child: d.upsell.isEmpty
              ? const Text(
                  'No businesses near their limits.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (final u in d.upsell)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          u.businessName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${u.planName} · ${u.limits.join(', ')}',
                        ),
                        onTap: () =>
                            context.push('/sa/businesses/${u.businessId}'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _RiskSection extends StatelessWidget {
  const _RiskSection({
    required this.title,
    required this.icon,
    required this.rows,
    required this.dateLabel,
    this.emptyDateText,
  });
  final String title;
  final IconData icon;
  final List<RiskRow> rows;
  final String dateLabel;
  final String? emptyDateText;

  @override
  Widget build(BuildContext context) => SectionCard(
    title: title,
    icon: icon,
    trailing: StatusPill(
      '${rows.length}',
      tone: rows.isEmpty ? PillTone.neutral : PillTone.warning,
    ),
    child: rows.isEmpty
        ? const Text(
            'Nothing to flag. 🎉',
            style: TextStyle(color: AppColors.muted),
          )
        : Column(
            children: [
              for (final r in rows)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    r.businessName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    [
                      if (r.planName != null) r.planName!,
                      '$dateLabel ${r.date == null ? (emptyDateText ?? '—') : formatDate(r.date)}',
                    ].join(' · '),
                  ),
                  trailing: const Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: AppColors.muted,
                  ),
                  onTap: () => context.push('/sa/businesses/${r.businessId}'),
                ),
            ],
          ),
  );
}
