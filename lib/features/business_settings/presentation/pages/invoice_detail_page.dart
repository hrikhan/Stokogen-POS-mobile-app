import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../../reports/presentation/widgets/money.dart';
import '../../../reports/presentation/widgets/stat_widgets.dart';
import '../../domain/entities/billing_entities.dart';
import '../cubit/billing_cubit.dart';
import 'billing_page.dart' show fmtDate, invoiceTone;

/// Invoice detail. The invoice object (with payments) comes from the list.
class InvoiceDetailPage extends StatelessWidget {
  const InvoiceDetailPage({super.key, required this.invoice});
  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final cur = invoice.currencySymbol;
    String m(String v) => Money.format(v, cur);
    final busy = context.select((BillingCubit c) => c.state.busy);

    return Scaffold(
      appBar: AppBar(title: Text(invoice.number)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          NeuContainer(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        invoice.planName ?? Money.label(invoice.kind),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    StatusPill(
                      Money.label(invoice.status),
                      tone: invoiceTone(invoice.status),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                StatRow('Issued', fmtDate(invoice.issuedAt)),
                StatRow(
                  'Due',
                  fmtDate(invoice.dueDate),
                  valueColor: invoice.isOverdue ? AppColors.dangerDark : null,
                ),
                if (invoice.periodStart != null)
                  StatRow(
                    'Period',
                    '${fmtDate(invoice.periodStart)} – ${fmtDate(invoice.periodEnd)}',
                  ),
                if (invoice.couponCode != null)
                  StatRow('Coupon', invoice.couponCode!),
                const Divider(height: 24),
                if (Money.value(invoice.discountAmount) > 0)
                  StatRow('Discount', '-${m(invoice.discountAmount)}'),
                StatRow('Total', m(invoice.totalAmount), bold: true),
                StatRow(
                  'Paid',
                  m(invoice.amountPaid),
                  valueColor: AppColors.successDark,
                ),
                StatRow(
                  'Balance due',
                  m(invoice.balanceDue),
                  bold: true,
                  valueColor: Money.value(invoice.balanceDue) > 0
                      ? AppColors.dangerDark
                      : null,
                ),
              ],
            ),
          ),
          if (invoice.note != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              invoice.note!,
              style: const TextStyle(color: AppColors.inkSoft),
            ),
          ],
          const SectionTitle('Payments'),
          if (invoice.payments.isEmpty)
            const Text(
              'No payments recorded yet.',
              style: TextStyle(color: AppColors.muted),
            )
          else
            for (final p in invoice.payments) ...[
              NeuContainer(
                depth: NeuDepth.raisedSm,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Icon(
                      p.isRefund ? LucideIcons.undo2 : LucideIcons.circleCheck,
                      color: p.isRefund ? AppColors.danger : AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.method,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            [
                              fmtDate(p.paidAt),
                              if (p.reference != null) p.reference!,
                            ].join(' · '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${p.isRefund ? '-' : ''}${m(p.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.isRefund
                            ? AppColors.dangerDark
                            : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          if (invoice.canCancel) ...[
            const SizedBox(height: AppSpacing.xl),
            NeuButton(
              label: 'Cancel plan request',
              icon: LucideIcons.circleX,
              style: NeuButtonStyle.secondary,
              loading: busy,
              onPressed: () async {
                final cubit = context.read<BillingCubit>();
                final nav = Navigator.of(context);
                final sure = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Cancel this request?'),
                    content: const Text('The unpaid invoice will be voided.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Keep'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Cancel request'),
                      ),
                    ],
                  ),
                );
                if (sure != true) return;
                await cubit.cancelRequest(invoice.id);
                nav.pop();
              },
            ),
          ],
        ],
      ),
    );
  }
}
