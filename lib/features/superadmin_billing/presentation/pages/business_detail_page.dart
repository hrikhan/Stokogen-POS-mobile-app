import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/invoice.dart';
import '../bloc/business_detail_cubit.dart';
import '../format.dart';
import '../widgets/business_actions.dart';
import '../widgets/common.dart';

class BusinessDetailPage extends StatelessWidget {
  const BusinessDetailPage({super.key, required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<BusinessDetailCubit>(param1: businessId)..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BusinessDetailCubit, BusinessDetailState>(
      listenWhen: (p, c) => p.notice != c.notice && c.notice != null,
      listener: (context, s) =>
          showAppSnack(context, s.notice!.message, error: s.notice!.error),
      builder: (context, s) {
        final cubit = context.read<BusinessDetailCubit>();
        return Scaffold(
          appBar: AppBar(
            title: Text(s.insights?.name ?? 'Business'),
            actions: [
              if (s.busy)
                const Padding(
                  padding: EdgeInsets.only(right: AppSpacing.lg),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
          body: switch (s.status) {
            DetailStatus.loading => const SkeletonList(
              count: 5,
              itemHeight: 120,
            ),
            DetailStatus.error => ErrorState(
              message: s.error ?? 'Could not load business.',
              onRetry: cubit.load,
            ),
            DetailStatus.success => RefreshIndicator(
              onRefresh: cubit.load,
              child: _Content(i: s.insights!, state: s),
            ),
          },
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.i, required this.state});
  final BusinessInsights i;
  final BusinessDetailState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BusinessDetailCubit>();
    final busy = state.busy;
    final sym = i.currencySymbol;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        // header
        NeuContainer(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      i.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  SubscriptionPill(i.status, isTrial: i.isTrial),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              InfoRow('Email', i.email),
              InfoRow('Phone', i.phone),
              InfoRow('Owner', i.ownerEmail),
              InfoRow('Last login', formatDateTime(i.ownerLastLogin)),
              InfoRow('Joined', formatDate(i.joinedAt)),
              InfoRow('Currency', i.currency),
              if (i.isSuspended && i.suspensionReason != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: StatusPill(
                    'Suspended: ${i.suspensionReason}',
                    tone: PillTone.danger,
                    icon: LucideIcons.ban,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // actions
        SectionCard(
          title: 'Actions',
          icon: LucideIcons.settings2,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ActionButton(
                label: 'Change plan',
                icon: LucideIcons.repeat,
                onPressed: busy ? null : () => _changePlan(context, cubit),
              ),
              ActionButton(
                label: 'Free trial',
                icon: LucideIcons.flaskConical,
                onPressed: busy ? null : () => _trial(context, cubit),
              ),
              ActionButton(
                label: 'Extend',
                icon: LucideIcons.calendarPlus,
                onPressed: busy ? null : () => _extend(context, cubit),
              ),
              if (i.isSuspended)
                ActionButton(
                  label: 'Reactivate',
                  icon: LucideIcons.circlePlay,
                  onPressed: busy ? null : () => _reactivate(context, cubit),
                )
              else
                ActionButton(
                  label: 'Suspend',
                  icon: LucideIcons.ban,
                  danger: true,
                  onPressed: busy ? null : () => _suspend(context, cubit),
                ),
              ActionButton(
                label: 'Resend login',
                icon: LucideIcons.mailCheck,
                onPressed: busy ? null : () => _resend(context, cubit),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // subscription
        SectionCard(
          title: 'Subscription',
          icon: LucideIcons.badgeCheck,
          child: Column(
            children: [
              InfoRow(
                'Plan',
                i.planName == null
                    ? 'None'
                    : '${i.planName} · ${i.billingCycle ?? ''}',
                bold: true,
              ),
              InfoRow('Status', titleCase(i.status)),
              InfoRow('Ends', formatDate(i.endDate)),
              if (i.daysLeft != null) InfoRow('Days left', '${i.daysLeft}'),
              InfoRow(
                'Access',
                i.readOnly ? 'Read-only' : 'Full',
                valueColor: i.readOnly
                    ? AppColors.dangerDark
                    : AppColors.successDark,
              ),
              if (i.mrr != null) InfoRow('MRR', formatMoney(i.mrr!)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // usage
        SectionCard(
          title: 'Plan usage',
          icon: LucideIcons.gauge,
          child: i.usage.isEmpty
              ? const Text(
                  'No usage data.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(children: [for (final u in i.usage) _UsageBar(u: u)]),
        ),
        const SizedBox(height: AppSpacing.lg),

        // billing
        SectionCard(
          title: 'Billing',
          icon: LucideIcons.wallet,
          child: Column(
            children: [
              InfoRow('Total billed', formatMoney(i.totalBilled, sym)),
              InfoRow('Total paid', formatMoney(i.totalPaid, sym)),
              InfoRow(
                'Outstanding',
                formatMoney(i.outstanding, sym),
                bold: true,
                valueColor: toDouble(i.outstanding) > 0
                    ? AppColors.dangerDark
                    : null,
              ),
              if (i.lastPaymentText != null)
                InfoRow('Last payment', i.lastPaymentText!),
              InfoRow('Trials granted', '${i.trialsGranted}'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // activity
        SectionCard(
          title: 'Activity',
          icon: LucideIcons.activity,
          child: KpiGrid(
            tiles: [
              KpiTile(
                label: 'Branches',
                value: '${i.branches}',
                icon: LucideIcons.store,
              ),
              KpiTile(
                label: 'Staff',
                value: '${i.staff}',
                icon: LucideIcons.users,
              ),
              KpiTile(
                label: 'Customers',
                value: '${i.customers}',
                icon: LucideIcons.userRound,
              ),
              KpiTile(
                label: 'Orders (30 d)',
                value: '${i.orders30d}',
                icon: LucideIcons.clipboardList,
                hint: '${i.ordersTotal} total',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(
            'Last order: ${formatDateTime(i.lastOrderAt)}',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // invoices
        SectionCard(
          title: 'Recent invoices',
          icon: LucideIcons.receipt,
          child: i.recentInvoices.isEmpty
              ? const Text(
                  'No invoices yet.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (final inv in i.recentInvoices)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          inv.number,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${formatDate(inv.issuedAt)} · ${formatMoney(inv.total, sym)}',
                        ),
                        trailing: StatusPill(
                          InvoiceStatus.parse(inv.status).label,
                          tone: invoiceTone(InvoiceStatus.parse(inv.status)),
                        ),
                        onTap: () => context.push('/sa/invoices/${inv.id}'),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // audit
        SectionCard(
          title: 'Recent activity log',
          icon: LucideIcons.history,
          child: i.audit.isEmpty
              ? const Text(
                  'Nothing logged yet.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (final a in i.audit)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          a.summary,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        subtitle: Text('${a.actor} · ${formatDateTime(a.at)}'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _changePlan(
    BuildContext context,
    BusinessDetailCubit cubit,
  ) async {
    final r = await showChangePlanSheet(
      context,
      state.plans,
      currentPlanId: i.planId,
    );
    if (r != null) {
      await cubit.changeSubscription(
        planId: r.planId,
        coupon: r.coupon,
        payment: r.payment,
      );
    }
  }

  Future<void> _trial(BuildContext context, BusinessDetailCubit cubit) async {
    final r = await showTrialSheet(context, state.plans);
    if (r != null) await cubit.grantTrial(planId: r.$1, days: r.$2);
  }

  Future<void> _extend(BuildContext context, BusinessDetailCubit cubit) async {
    final r = await showExtendSheet(context);
    if (r != null) await cubit.extend(days: r.$1, reason: r.$2);
  }

  Future<void> _suspend(BuildContext context, BusinessDetailCubit cubit) async {
    final reason = await showReasonSheet(
      context,
      title: 'Suspend business',
      description:
          'The business becomes read-only. The reason is shown to them and emailed to the owner.',
      action: 'Suspend',
    );
    if (reason != null) await cubit.suspend(reason);
  }

  Future<void> _reactivate(
    BuildContext context,
    BusinessDetailCubit cubit,
  ) async {
    if (await confirm(
      context,
      title: 'Reactivate ${i.name}?',
      message: 'Ends the suspension. The owner is emailed.',
      action: 'Reactivate',
    )) {
      await cubit.reactivate();
    }
  }

  Future<void> _resend(BuildContext context, BusinessDetailCubit cubit) async {
    if (await confirm(
      context,
      title: 'Resend login details?',
      message:
          'Creates a new temporary password and emails it to ${i.ownerEmail}. Their current password and sessions stop working.',
      action: 'Send',
      danger: true,
    )) {
      await cubit.resendLogin();
    }
  }
}

double toDouble(String v) => double.tryParse(v) ?? 0;

class _UsageBar extends StatelessWidget {
  const _UsageBar({required this.u});
  final UsageRow u;

  @override
  Widget build(BuildContext context) {
    final limit = u.limit;
    final ratio = limit == null || limit == 0
        ? 0.0
        : (u.used / limit).clamp(0.0, 1.0);
    final color = u.reached
        ? AppColors.danger
        : (ratio >= 0.8 ? AppColors.warning : AppColors.brand);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${u.label}${u.period == 'monthly' ? ' (monthly)' : ''}',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              Text(
                limit == null ? '${u.used} / ∞' : '${u.used} / $limit',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: u.reached ? AppColors.dangerDark : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: limit == null ? 0 : ratio,
              minHeight: 6,
              backgroundColor: AppColors.lineStrong,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
