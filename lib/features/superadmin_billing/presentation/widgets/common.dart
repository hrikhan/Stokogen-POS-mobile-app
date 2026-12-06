import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/paginated.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/invoice.dart';
import '../format.dart';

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

class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color = AppColors.brand,
    this.hint,
  });
  final String label;
  final String value;
  final IconData? icon;
  final Color color;
  final String? hint;

  @override
  Widget build(BuildContext context) => NeuContainer(
    depth: NeuDepth.raisedSm,
    radius: AppRadius.md,
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 2),
          Text(
            hint!,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ],
    ),
  );
}

/// Two-column grid of equal-height tiles.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.tiles});
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.md,
    runSpacing: AppSpacing.md,
    children: [
      for (final t in tiles)
        SizedBox(
          width:
              (MediaQuery.sizeOf(context).width -
                  AppSpacing.lg * 2 -
                  AppSpacing.md) /
              2,
          child: t,
        ),
    ],
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow(
    this.label,
    this.value, {
    super.key,
    this.bold = false,
    this.valueColor,
  });
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor ?? AppColors.ink,
              fontSize: 13.5,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Vertical bars with value labels. Pure widgets, no chart package.
class BarChartMini extends StatelessWidget {
  const BarChartMini({
    super.key,
    required this.labels,
    required this.values,
    required this.symbol,
    this.money = true,
  });
  final List<String> labels;
  final List<double> values;
  final String symbol;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final max = values.fold<double>(0, (m, v) => v > m ? v : m);
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Semantics(
                label:
                    '${labels[i]}: ${money ? formatMoney(values[i].toStringAsFixed(2), symbol) : values[i].toStringAsFixed(0)}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (values[i] > 0)
                      Text(
                        money
                            ? formatCompact(
                                values[i].toStringAsFixed(2),
                                symbol,
                              )
                            : values[i].toStringAsFixed(0),
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.inkSoft,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                      ),
                    const SizedBox(height: 3),
                    AnimatedContainer(
                      duration: AppMotion.transition,
                      curve: AppMotion.curve,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: max <= 0 ? 4 : (4 + 110 * (values[i] / max)),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: values[i] > 0
                              ? const [AppColors.brand, AppColors.brandStrong]
                              : [AppColors.lineStrong, AppColors.lineStrong],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[i],
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.muted,
                      ),
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Subscription status -> colored pill.
class SubscriptionPill extends StatelessWidget {
  const SubscriptionPill(this.status, {super.key, this.isTrial = false});
  final String status;
  final bool isTrial;

  @override
  Widget build(BuildContext context) {
    final tone = switch (status) {
      'active' => PillTone.success,
      'grace' => PillTone.warning,
      'expired' || 'suspended' => PillTone.danger,
      _ => PillTone.neutral,
    };
    final label = status == 'none' ? 'No plan' : titleCase(status);
    return StatusPill(
      isTrial && status == 'active' ? 'Trial' : label,
      tone: tone,
    );
  }
}

PillTone invoiceTone(InvoiceStatus s) => switch (s) {
  InvoiceStatus.paid => PillTone.success,
  InvoiceStatus.partiallyPaid => PillTone.warning,
  InvoiceStatus.unpaid => PillTone.info,
  InvoiceStatus.voided => PillTone.neutral,
  InvoiceStatus.refunded => PillTone.danger,
};

const paymentMethods = <(String label, String value)>[
  ('UPI', 'UPI'),
  ('Bank transfer', 'BANK_TRANSFER'),
  ('Cash', 'CASH'),
  ('Card', 'CARD'),
  ('Cheque', 'CHEQUE'),
  ('Other', 'OTHER'),
];

/// Wrap of selectable neumorphic chips for small option sets.
class ChoiceWrap<V> extends StatelessWidget {
  const ChoiceWrap({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });
  final List<(String label, V value)> options;
  final V? selected;
  final ValueChanged<V> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      for (final (label, value) in options)
        Semantics(
          button: true,
          selected: value == selected,
          label: label,
          child: GestureDetector(
            onTap: () => onSelected(value),
            child: NeuContainer(
              depth: value == selected ? NeuDepth.inset : NeuDepth.raisedSm,
              radius: AppRadius.pill,
              borderColor: value == selected ? AppColors.brand : null,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: value == selected
                      ? AppColors.brandStrong
                      : AppColors.inkSoft,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Shows a bottom sheet with a scroll-safe, keyboard-aware form.
Future<T?> showFormSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.canvas,
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.lg),
            builder(c),
          ],
        ),
      ),
    ),
  ),
);

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Confirm',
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
            action,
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

/// Disables write actions with a clear reason while busy.
class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.danger = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.5 : 1,
    child: GestureDetector(
      onTap: onPressed,
      child: NeuContainer(
        depth: NeuDepth.raisedSm,
        radius: AppRadius.md,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: danger ? AppColors.danger : AppColors.brand,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: danger ? AppColors.dangerDark : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Simple labelled amount list (by plan / by method).
class AmountList extends StatelessWidget {
  const AmountList({super.key, required this.rows, required this.symbol});
  final List<(String label, String amount)> rows;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Text(
        'No data for this period.',
        style: TextStyle(color: AppColors.muted),
      );
    }
    final max = rows.fold<double>(
      0,
      (m, r) => toNum(r.$2) > m ? toNum(r.$2) : m,
    );
    return Column(
      children: [
        for (final (label, amount) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label, style: const TextStyle(fontSize: 13)),
                    ),
                    Text(
                      formatMoney(amount, symbol),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: max <= 0 ? 0 : toNum(amount) / max,
                    minHeight: 6,
                    backgroundColor: AppColors.lineStrong,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

IconData methodIcon(String m) => switch (m) {
  'UPI' => LucideIcons.smartphone,
  'CASH' => LucideIcons.banknote,
  'CARD' => LucideIcons.creditCard,
  _ => LucideIcons.landmark,
};
