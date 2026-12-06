import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../reports/presentation/widgets/money.dart';
import '../../../reports/presentation/widgets/stat_widgets.dart';
import '../../domain/entities/billing_entities.dart';
import '../../domain/usecases/settings_usecases.dart';
import '../cubit/billing_cubit.dart';
import 'invoice_detail_page.dart';
import '../widgets/edit_permission.dart';

String fmtDate(DateTime? d) {
  if (d == null) return '—';
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

PillTone invoiceTone(String status) => switch (status) {
  'PAID' => PillTone.success,
  'PARTIALLY_PAID' => PillTone.warning,
  'UNPAID' => PillTone.danger,
  'REFUNDED' => PillTone.info,
  _ => PillTone.neutral,
};

class BillingPage extends StatelessWidget {
  const BillingPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => BillingCubit(
      subscription: sl<GetCurrentSubscription>(),
      usage: sl<GetPlanUsage>(),
      invoices: sl<GetMyInvoices>(),
      paymentInfo: sl<GetPaymentInfo>(),
      cancel: sl<CancelPlanRequest>(),
    )..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BillingCubit>();
    // Billing endpoints are for the business admin only; managers get 403.
    if (!isBusinessAdmin(context)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Billing')),
        body: const EmptyState(
          icon: LucideIcons.lock,
          title: 'Owner only',
          message: 'Billing is available to the business owner.',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Billing & plan')),
      body: BlocConsumer<BillingCubit, BillingState>(
        listenWhen: (p, c) =>
            c.notice != null ||
            (c.error != null &&
                p.error != c.error &&
                c.status == BillingStatus.ready),
        listener: (context, s) {
          if (s.notice != null) showAppSnack(context, s.notice!);
          if (s.error != null && s.status == BillingStatus.ready) {
            showAppSnack(context, s.error!, error: true);
          }
        },
        builder: (context, s) {
          if (s.status == BillingStatus.loading) {
            return const SkeletonList(count: 4, itemHeight: 110);
          }
          if (s.status == BillingStatus.error) {
            return ErrorState(
              message: s.error ?? 'Could not load billing.',
              onRetry: cubit.load,
            );
          }
          return NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
                cubit.loadMoreInvoices();
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: [
                  _PlanCard(sub: s.subscription),
                  const SizedBox(height: AppSpacing.md),
                  NeuButton(
                    label: s.subscription == null
                        ? 'Choose a plan'
                        : 'Renew or change plan',
                    icon: LucideIcons.badgePlus,
                    onPressed: () async {
                      final created = await context.push<bool>(
                        '/settings/billing/request-plan',
                      );
                      if (created == true) cubit.load();
                    },
                  ),
                  if (s.usage.isNotEmpty) ...[
                    const SectionTitle('Plan usage'),
                    _UsageCard(limits: s.usage),
                  ],
                  if (s.paymentInfo != null && s.paymentInfo!.paymentInstructions.isNotEmpty) ...[
                    const SectionTitle('How to pay'),
                    _PayCard(info: s.paymentInfo!),
                  ],
                  SectionTitle(
                    'Invoices',
                    trailing: Text(
                      '${s.invoices.length}${s.hasMoreInvoices ? '+' : ''}',
                    ),
                  ),
                  if (s.invoices.isEmpty)
                    const NeuContainer(
                      depth: NeuDepth.raisedSm,
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Center(
                        child: Text(
                          'No invoices yet',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    ),
                  for (final inv in s.invoices) ...[
                    _InvoiceTile(
                      inv: inv,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BlocProvider.value(
                            value: cubit,
                            child: InvoiceDetailPage(invoice: inv),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (s.loadingMore)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.sub});
  final SubscriptionInfo? sub;

  @override
  Widget build(BuildContext context) {
    if (sub == null) {
      return const NeuContainer(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            Icon(LucideIcons.badgeAlert, color: AppColors.warning),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Text('You do not have an active plan yet.')),
          ],
        ),
      );
    }
    final left = sub!.endDate?.difference(DateTime.now()).inDays;
    return NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.crown, color: AppColors.brand),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  sub!.planName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (sub!.isTrial) const StatusPill('Trial', tone: PillTone.info),
              if (!sub!.isActive)
                const StatusPill('Inactive', tone: PillTone.danger),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          StatRow('Started', fmtDate(sub!.startDate)),
          StatRow('Ends', fmtDate(sub!.endDate)),
          if (left != null)
            StatRow(
              'Time left',
              left < 0 ? 'Ended' : '$left days',
              valueColor: left < 0
                  ? AppColors.dangerDark
                  : (left <= 7 ? AppColors.warningDark : null),
            ),
        ],
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  const _UsageCard({required this.limits});
  final List<UsageLimit> limits;

  @override
  Widget build(BuildContext context) => NeuContainer(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      children: [
        for (final l in limits)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.period == 'month'
                            ? '${l.label} (this month)'
                            : l.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      l.limit == null
                          ? '${l.used} · unlimited'
                          : '${l.used} / ${l.limit}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: l.reached ? AppColors.dangerDark : AppColors.ink,
                      ),
                    ),
                  ],
                ),
                if (l.fraction != null) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: l.fraction,
                      backgroundColor: AppColors.line,
                      color: l.reached
                          ? AppColors.danger
                          : (l.fraction! > 0.8
                                ? AppColors.warning
                                : AppColors.brand),
                    ),
                  ),
                ],
                if (l.reached)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Limit reached. Upgrade your plan to add more.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.dangerDark,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _PayCard extends StatelessWidget {
  const _PayCard({required this.info});
  final PaymentInfo info;

  @override
  Widget build(BuildContext context) => NeuContainer(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(info.companyName, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        // Keep the line breaks of the instructions.
        SelectableText(info.paymentInstructions),
        if (info.companyEmail != null || info.companyPhone != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            [
              info.companyEmail,
              info.companyPhone,
            ].whereType<String>().join(' · '),
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ],
    ),
  );
}

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({required this.inv, required this.onTap});
  final Invoice inv;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: NeuContainer(
      depth: NeuDepth.raisedSm,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inv.number,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${inv.planName ?? Money.label(inv.kind)} · ${fmtDate(inv.issuedAt)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Money.format(inv.totalAmount, inv.currencySymbol),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              StatusPill(
                inv.isOverdue && inv.status != 'PAID'
                    ? 'Overdue'
                    : Money.label(inv.status),
                tone: inv.isOverdue ? PillTone.danger : invoiceTone(inv.status),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
