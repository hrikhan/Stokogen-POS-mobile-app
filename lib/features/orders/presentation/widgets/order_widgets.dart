import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/money.dart';
import '../../domain/order_entities.dart';

/// Currency code of the selected branch (empty until branches load).
String currencyOf(BuildContext context) =>
    context.select((BranchCubit b) => b.state.selected?.currencyCode ?? '');

String formatDateTime(DateTime? dt) =>
    dt == null ? '' : DateFormat('dd MMM, hh:mm a').format(dt.toLocal());

PillTone paymentTone(PaymentStatus s) => switch (s) {
  PaymentStatus.paid => PillTone.success,
  PaymentStatus.partial => PillTone.warning,
  PaymentStatus.unpaid => PillTone.danger,
  PaymentStatus.refunded => PillTone.info,
};

PillTone lineTone(LineStatus s) => switch (s) {
  LineStatus.served => PillTone.success,
  LineStatus.ready => PillTone.info,
  LineStatus.preparing => PillTone.warning,
  LineStatus.cancelled => PillTone.danger,
  LineStatus.pending => PillTone.neutral,
};

IconData typeIcon(OrderType t) => switch (t) {
  OrderType.dineIn => LucideIcons.utensils,
  OrderType.takeaway => LucideIcons.shoppingBag,
  OrderType.delivery => LucideIcons.bike,
  OrderType.online => LucideIcons.globe,
};

class PaymentStatusPill extends StatelessWidget {
  const PaymentStatusPill(this.status, {super.key});
  final PaymentStatus status;

  @override
  Widget build(BuildContext context) =>
      StatusPill(status.label, tone: paymentTone(status));
}

/// Label/value row used in totals blocks.
class SummaryRow extends StatelessWidget {
  const SummaryRow(
    this.label,
    this.value, {
    super.key,
    this.bold = false,
    this.color,
  });
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 17 : 14,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      color:
          color ??
          (bold
              ? Theme.of(context).colorScheme.onSurface
              : Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.75)),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.icon,
  });
  final String title;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => NeuContainer(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: AppColors.brand),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    ),
  );
}

/// One order in the list.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.currency,
    required this.onTap,
  });
  final Order order;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final where = order.type == OrderType.dineIn && order.tables.isNotEmpty
        ? 'Table ${order.tableLabel}'
        : order.type.label;
    return InkWell(
      borderRadius: AppRadius.lgAll,
      onTap: onTap,
      child: NeuContainer(
        depth: NeuDepth.raisedSm,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(typeIcon(order.type), size: 18, color: AppColors.brand),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    order.number,
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PaymentStatusPill(order.paymentStatus),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      where,
                      if (order.customer != null) order.customer!.name,
                      '${order.items.fold<int>(0, (a, l) => a + l.quantity)} items',
                    ].join(' · '),
                    style: Theme.of(context).textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  order.payable.format(currency),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  formatDateTime(order.createdAt),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const Spacer(),
                if (order.due.isPositive &&
                    order.paymentStatus != PaymentStatus.refunded)
                  Text(
                    'Due ${order.due.format(currency)}',
                    style: const TextStyle(
                      color: AppColors.dangerDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirm dialog helper. Returns true when confirmed.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(
            confirmLabel,
            style: TextStyle(
              color: danger ? AppColors.danger : AppColors.brandStrong,
            ),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Currency-aware money text.
String money(Money m, String currency) => m.format(currency);
