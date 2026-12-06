import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/order_entities.dart';
import '../order_access.dart';
import '../receipt_cubit.dart';
import '../receipt_export.dart';
import '../widgets/order_widgets.dart';

/// Pre-bill (unpaid) or receipt (paid), shareable as PDF / text / email.
class ReceiptPage extends StatelessWidget {
  const ReceiptPage({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ReceiptCubit>(param1: orderId)..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  bool _sharing = false;

  Future<void> _sharePdf(Receipt r) async {
    setState(() => _sharing = true);
    try {
      final f = await receiptPdf(r);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path, mimeType: 'application/pdf')],
          subject: 'Receipt ${r.number}',
        ),
      );
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not create the PDF.', error: true);
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<String?> _askEmail() {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Email receipt'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            hintText: 'Leave empty to use the customer\'s email',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canManage = canManageOrders(
      context.select((AuthBloc b) => b.state.user),
    );
    return BlocConsumer<ReceiptCubit, ReceiptState>(
      listenWhen: (p, c) => c.toast != null && p.toast != c.toast,
      listener: (c, s) => showAppSnack(c, s.toast!, error: s.toastIsError),
      builder: (context, s) {
        final cubit = context.read<ReceiptCubit>();
        final r = s.receipt;
        final isPaid = r?.paymentStatus == PaymentStatus.paid;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              r == null ? 'Receipt' : (isPaid ? 'Receipt' : 'Pre-bill'),
            ),
          ),
          body: switch (s.status) {
            ReceiptStatus.loading => const SkeletonList(
              itemHeight: 220,
              count: 2,
            ),
            ReceiptStatus.error => ErrorState(
              message: s.error ?? '',
              onRetry: cubit.load,
            ),
            ReceiptStatus.ready => ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _Paper(receipt: r!),
                const SizedBox(height: 24),
              ],
            ),
          },
          bottomNavigationBar: r == null
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: NeuButton(
                            label: 'Text',
                            icon: LucideIcons.messageSquare,
                            style: NeuButtonStyle.secondary,
                            onPressed: () => SharePlus.instance.share(
                              ShareParams(
                                text: receiptText(r),
                                subject: 'Receipt ${r.number}',
                              ),
                            ),
                          ),
                        ),
                        if (canManage) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: NeuButton(
                              label: 'Email',
                              icon: LucideIcons.mail,
                              style: NeuButtonStyle.secondary,
                              loading: s.busy,
                              onPressed: () async {
                                final to = await _askEmail();
                                if (to != null) {
                                  cubit.email(to: to.isEmpty ? null : to);
                                }
                              },
                            ),
                          ),
                        ],
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          flex: 2,
                          child: NeuButton(
                            label: 'Share PDF',
                            icon: LucideIcons.share2,
                            loading: _sharing,
                            onPressed: () => _sharePdf(r),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// Paper-like receipt card (always light, like printed paper).
class _Paper extends StatelessWidget {
  const _Paper({required this.receipt});
  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    final r = receipt;
    const ink = AppColors.ink;
    Widget row(String l, String v, {bool bold = false, Color? color}) =>
        SummaryRow(l, v, bold: bold, color: color);

    return NeuContainer(
      color: Colors.white,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (r.logoUrl != null && r.logoUrl!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Center(
                child: Image.network(
                  r.logoUrl!,
                  height: 48,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          Center(
            child: Text(
              r.businessName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
          ),
          Center(
            child: Text(
              r.branchName,
              style: const TextStyle(color: AppColors.inkSoft),
            ),
          ),
          if (r.branchAddress.isNotEmpty)
            Center(
              child: Text(
                r.branchAddress,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            ),
          if (r.businessPhone.isNotEmpty)
            Center(
              child: Text(
                r.businessPhone,
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            ),
          const Divider(height: 28),
          row('Receipt', r.number, bold: true),
          row('Date', receiptTime(r.orderedAt)),
          row('Type', r.orderTypeLabel),
          if (r.tables.isNotEmpty) row('Table', r.tables.join(', ')),
          if (r.customerName != null) row('Customer', r.customerName!),
          if (r.waiter != null) row('Waiter', r.waiter!),
          const Divider(height: 28),
          for (final i in r.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i.quantity}× ',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandStrong,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          i.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                      ),
                      Text(
                        r.fmt(i.totalPrice),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                  for (final e in [...i.modifiers, ...i.addons])
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: Text(
                        '+ $e',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  if ((i.note ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: Text(
                        '“${i.note}”',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const Divider(height: 28),
          row('Subtotal', r.fmt(r.subtotal)),
          if (r.discount.isPositive)
            row(
              'Discount${r.offerCode == null ? '' : ' (${r.offerCode})'}',
              '-${r.fmt(r.discount)}',
              color: AppColors.successDark,
            ),
          if (r.tax.isPositive) row('VAT ${r.vatPercent}%', r.fmt(r.tax)),
          if (r.serviceCharge.isPositive)
            row('Service charge', r.fmt(r.serviceCharge)),
          if (r.deliveryCharge.isPositive)
            row('Delivery charge', r.fmt(r.deliveryCharge)),
          const Divider(height: 20),
          row('Total', r.fmt(r.total), bold: true),
          row('Paid', r.fmt(r.paid), color: AppColors.successDark),
          row(
            'Due',
            r.fmt(r.due),
            bold: true,
            color: r.due.isPositive
                ? AppColors.dangerDark
                : AppColors.successDark,
          ),
          if (r.payments.isNotEmpty) ...[
            const Divider(height: 28),
            for (final p in r.payments) row(p.method, r.fmt(p.amount)),
          ],
          if (r.pointsEarned != null) ...[
            const Divider(height: 28),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                StatusPill(
                  'Earned ${r.pointsEarned} pts',
                  tone: PillTone.success,
                  icon: LucideIcons.star,
                ),
                StatusPill(
                  'Used ${r.pointsRedeemed} pts',
                  tone: PillTone.warning,
                ),
                StatusPill(
                  'Balance ${r.pointsBalance} pts',
                  tone: PillTone.info,
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Center(child: PaymentStatusPill(r.paymentStatus)),
          if (r.notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Text(
                'Note: ${r.notes}',
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
