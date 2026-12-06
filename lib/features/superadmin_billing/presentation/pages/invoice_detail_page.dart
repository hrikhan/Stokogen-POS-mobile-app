import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/network/paginated.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/invoice.dart';
import '../bloc/business_detail_cubit.dart' show DetailStatus;
import '../bloc/invoice_detail_cubit.dart';
import '../format.dart';
import '../widgets/business_actions.dart';
import '../widgets/common.dart';
import '../widgets/invoice_actions.dart';

class InvoiceDetailPage extends StatelessWidget {
  const InvoiceDetailPage({super.key, required this.invoiceId});
  final String invoiceId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<InvoiceDetailCubit>(param1: invoiceId)..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InvoiceDetailCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<InvoiceDetailCubit, InvoiceDetailState>(
          listenWhen: (p, c) => p.notice != c.notice && c.notice != null,
          listener: (context, s) =>
              showAppSnack(context, s.notice!.message, error: s.notice!.error),
        ),
        BlocListener<InvoiceDetailCubit, InvoiceDetailState>(
          listenWhen: (p, c) => p.file != c.file && c.file != null,
          listener: (context, s) => SharePlus.instance.share(
            ShareParams(
              files: [XFile(s.file!.path, mimeType: 'text/html')],
              text: 'Invoice ${s.invoice?.number ?? ''}',
            ),
          ),
        ),
      ],
      child: BlocBuilder<InvoiceDetailCubit, InvoiceDetailState>(
        builder: (context, s) => Scaffold(
          appBar: AppBar(
            title: Text(s.invoice?.number ?? 'Invoice'),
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
              count: 4,
              itemHeight: 130,
            ),
            DetailStatus.error => ErrorState(
              message: s.error ?? 'Could not load invoice.',
              onRetry: cubit.load,
            ),
            DetailStatus.success => RefreshIndicator(
              onRefresh: cubit.load,
              child: _Content(i: s.invoice!, busy: s.busy),
            ),
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.i, required this.busy});
  final Invoice i;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InvoiceDetailCubit>();
    final canPay = i.status.isOpen && toNum(i.balance) > 0;
    final canRefund =
        (i.status == InvoiceStatus.paid ||
            i.status == InvoiceStatus.partiallyPaid) &&
        toNum(i.netPaid) > 0;
    final canVoid = i.status == InvoiceStatus.unpaid && i.payments.isEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        NeuContainer(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatMoney(i.total, i.symbol),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  StatusPill(i.status.label, tone: invoiceTone(i.status)),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusPill(
                    i.isPlanRequest ? 'Plan request' : 'Subscription',
                    tone: PillTone.info,
                  ),
                  if (i.isOverdue)
                    const StatusPill(
                      'Overdue',
                      tone: PillTone.danger,
                      icon: LucideIcons.clockAlert,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              GestureDetector(
                onTap: i.businessId.isEmpty
                    ? null
                    : () => context.push('/sa/businesses/${i.businessId}'),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.store,
                      size: 16,
                      color: AppColors.brand,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        i.businessName,
                        style: const TextStyle(
                          color: AppColors.brandStrong,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                i.ownerEmail,
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Actions',
          icon: LucideIcons.settings2,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (canPay)
                ActionButton(
                  label: 'Record payment',
                  icon: LucideIcons.circleDollarSign,
                  onPressed: busy ? null : () => _pay(context, cubit),
                ),
              if (canRefund)
                ActionButton(
                  label: 'Refund',
                  icon: LucideIcons.undo2,
                  onPressed: busy ? null : () => _refund(context, cubit),
                ),
              if (canVoid)
                ActionButton(
                  label: i.isPlanRequest ? 'Reject / void' : 'Void',
                  icon: LucideIcons.circleX,
                  danger: true,
                  onPressed: busy ? null : () => _void(context, cubit),
                ),
              if (i.status.isOpen)
                ActionButton(
                  label: 'Email',
                  icon: LucideIcons.mail,
                  onPressed: busy ? null : cubit.send,
                ),
              ActionButton(
                label: 'Print / share',
                icon: LucideIcons.printer,
                onPressed: busy ? null : cubit.print,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Amounts',
          icon: LucideIcons.calculator,
          child: Column(
            children: [
              InfoRow('Original', formatMoney(i.original, i.symbol)),
              if (toNum(i.discount) > 0)
                InfoRow(
                  'Discount${i.couponCode == null ? '' : ' (${i.couponCode})'}',
                  '−${formatMoney(i.discount, i.symbol)}',
                ),
              InfoRow('Total', formatMoney(i.total, i.symbol), bold: true),
              InfoRow('Paid', formatMoney(i.paid, i.symbol)),
              if (toNum(i.refunded) > 0)
                InfoRow(
                  'Refunded',
                  formatMoney(i.refunded, i.symbol),
                  valueColor: AppColors.dangerDark,
                ),
              InfoRow('Net paid', formatMoney(i.netPaid, i.symbol)),
              InfoRow(
                'Balance due',
                formatMoney(i.balance, i.symbol),
                bold: true,
                valueColor: toNum(i.balance) > 0
                    ? AppColors.dangerDark
                    : AppColors.successDark,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Details',
          icon: LucideIcons.info,
          child: Column(
            children: [
              InfoRow('Plan', '${i.planName} · ${i.billingCycle}'),
              InfoRow('Issued', formatDateTime(i.issuedAt)),
              InfoRow('Due date', formatDateOnly(i.dueDate)),
              InfoRow(
                'Period',
                '${formatDate(i.periodStart)} – ${formatDate(i.periodEnd)}',
              ),
              if (i.voidReason.isNotEmpty) InfoRow('Void reason', i.voidReason),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Payments & refunds',
          icon: LucideIcons.wallet,
          child: i.payments.isEmpty
              ? const Text(
                  'Nothing recorded yet.',
                  style: TextStyle(color: AppColors.muted),
                )
              : Column(
                  children: [
                    for (final p in i.payments)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          p.isRefund
                              ? LucideIcons.undo2
                              : methodIcon(p.methodDisplay),
                          color: p.isRefund
                              ? AppColors.danger
                              : AppColors.success,
                        ),
                        title: Text(
                          '${p.isRefund ? 'Refund' : 'Payment'} · ${p.methodDisplay}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          [
                            formatDateTime(p.paidAt),
                            if (p.reference.isNotEmpty) p.reference,
                            if (p.note.isNotEmpty) p.note,
                          ].join('\n'),
                        ),
                        isThreeLine:
                            p.reference.isNotEmpty || p.note.isNotEmpty,
                        trailing: Text(
                          '${p.isRefund ? '−' : '+'}${formatMoney(p.amount, i.symbol)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: p.isRefund
                                ? AppColors.dangerDark
                                : AppColors.successDark,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _pay(BuildContext context, InvoiceDetailCubit cubit) async {
    final input = await showRecordPaymentSheet(context, i);
    if (input == null || !context.mounted) return;
    if (await confirm(
      context,
      title: 'Record ${formatMoney(input.amount ?? i.balance, i.symbol)}?',
      message:
          'This is recorded as money received and counts as income. It cannot be deleted, only refunded.',
      action: 'Record',
    )) {
      await cubit.recordPayment(input);
    }
  }

  Future<void> _refund(BuildContext context, InvoiceDetailCubit cubit) async {
    final r = await showRefundSheet(context, i);
    if (r == null || !context.mounted) return;
    if (await confirm(
      context,
      title: 'Refund ${formatMoney(r.amount ?? i.netPaid, i.symbol)}?',
      message: r.endSubscription
          ? 'The money is recorded as returned and the subscription ends now.'
          : 'The money is recorded as returned.',
      action: 'Refund',
      danger: true,
    )) {
      await cubit.recordRefund(
        method: r.method,
        amount: r.amount,
        reference: r.reference,
        note: r.note,
        endSubscription: r.endSubscription,
      );
    }
  }

  Future<void> _void(BuildContext context, InvoiceDetailCubit cubit) async {
    final reason = await showReasonSheet(
      context,
      title: i.isPlanRequest ? 'Reject plan request' : 'Void invoice',
      description:
          'Cancels this unpaid invoice. It does not change the subscription.',
      action: 'Void invoice',
      hint: 'Reason',
    );
    if (reason != null) await cubit.voidInvoice(reason);
  }
}
