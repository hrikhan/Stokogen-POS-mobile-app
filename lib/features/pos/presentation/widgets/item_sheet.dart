import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../../menu/domain/menu_entities.dart';
import '../../../orders/domain/money.dart';
import '../../domain/cart.dart';
import '../../domain/item_selection.dart';

/// Bottom sheet to configure one item. Pops a [CartLine] when added.
Future<CartLine?> showItemSheet(
  BuildContext context,
  MenuItem item, {
  required String currency,
}) => showModalBottomSheet<CartLine>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
  builder: (_) => _ItemSheet(item: item, currency: currency),
);

class _ItemSheet extends StatefulWidget {
  const _ItemSheet({required this.item, required this.currency});
  final MenuItem item;
  final String currency;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  late ItemSelection _sel = ItemSelection.initial(widget.item);
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _set(ItemSelection s) => setState(() => _sel = s);

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final cur = widget.currency;
    final error = _sel.validate(item);
    final variants = item.variants.where((v) => v.isAvailable).toList();
    final addons = item.addons.where((a) => a.isAvailable).toList();
    final lineTotal = _sel.unitTotal(item) * _sel.quantity;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              children: [
                Text(item.name, style: Theme.of(context).textTheme.titleLarge),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                if (variants.length > 1) ...[
                  const _Heading('Size', required: true),
                  for (final v in variants)
                    _OptionTile(
                      selected: _sel.variantId == v.id,
                      radio: true,
                      title: v.name,
                      trailing: Money.parse(v.finalPrice).format(cur),
                      onTap: () => _set(_sel.copyWith(variantId: v.id)),
                    ),
                ],
                for (final g in item.modifierGroups.where(
                  (g) => g.options.any((o) => o.isAvailable),
                )) ...[
                  _Heading(
                    g.name,
                    required: ItemSelection.groupMin(g) > 0,
                    hint: ItemSelection.groupCap(g) == 1
                        ? 'Choose 1'
                        : 'Choose ${ItemSelection.groupMin(g) > 0 ? '${ItemSelection.groupMin(g)}–' : 'up to '}${ItemSelection.groupCap(g)}',
                  ),
                  for (final o in g.options.where((o) => o.isAvailable))
                    _OptionTile(
                      selected: _sel.modifierIds.contains(o.id),
                      radio: ItemSelection.groupCap(g) == 1,
                      title: o.name,
                      trailing: Money.parse(o.extraPrice).isPositive
                          ? '+${Money.parse(o.extraPrice).format(cur)}'
                          : null,
                      onTap: () => _set(_sel.toggleModifier(g, o)),
                    ),
                ],
                if (addons.isNotEmpty) ...[
                  const _Heading('Add-ons'),
                  for (final a in addons)
                    _AddonRow(
                      addon: a,
                      count: _sel.addonCounts[a.id] ?? 0,
                      currency: cur,
                      onChanged: (c) => _set(_sel.withAddon(a, c)),
                    ),
                ],
                const _Heading('Note for the kitchen'),
                NeuTextField(
                  controller: _note,
                  hint: 'e.g. well done, no onion',
                  prefixIcon: LucideIcons.messageSquare,
                  onChanged: (v) => _set(_sel.copyWith(note: v)),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        error,
                        style: const TextStyle(
                          color: AppColors.dangerDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      QtyStepper(
                        value: _sel.quantity,
                        onChanged: (q) =>
                            _set(_sel.copyWith(quantity: q < 1 ? 1 : q)),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: NeuButton(
                          label: 'Add · ${lineTotal.format(cur)}',
                          icon: LucideIcons.plus,
                          onPressed: error != null
                              ? null
                              : () {
                                  HapticFeedback.mediumImpact();
                                  Navigator.pop(context, _sel.toLine(item));
                                },
                        ),
                      ),
                    ],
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

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.required = false, this.hint});
  final String text;
  final bool required;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
    child: Row(
      children: [
        Text(text, style: Theme.of(context).textTheme.titleMedium),
        if (required) ...[
          const SizedBox(width: AppSpacing.sm),
          const StatusPill('Required', tone: PillTone.warning),
        ],
        if (hint != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            hint!,
            style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
        ],
      ],
    ),
  );
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.selected,
    required this.radio,
    required this.title,
    required this.onTap,
    this.trailing,
  });
  final bool selected;
  final bool radio;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = radio
        ? (selected ? LucideIcons.circleDot : LucideIcons.circle)
        : (selected ? LucideIcons.squareCheck : LucideIcons.square);
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: AppRadius.mdAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? AppColors.brand : AppColors.muted,
              size: 22,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddonRow extends StatelessWidget {
  const _AddonRow({
    required this.addon,
    required this.count,
    required this.currency,
    required this.onChanged,
  });
  final MenuAddon addon;
  final int count;
  final String currency;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                addon.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '+${Money.parse(addon.price).format(currency)}'
                '${addon.maxQuantity > 1 ? ' · max ${addon.maxQuantity}' : ''}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        QtyStepper(
          value: count,
          min: 0,
          max: addon.maxQuantity < 1 ? 1 : addon.maxQuantity,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

/// Compact − n + control with 48dp targets.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max,
  });
  final int value;
  final int min;
  final int? max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, bool enabled, VoidCallback onTap, String label) =>
        Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: enabled
                ? () {
                    HapticFeedback.selectionClick();
                    onTap();
                  }
                : null,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                size: 20,
                color: enabled ? AppColors.brand : AppColors.muted,
              ),
            ),
          ),
        );
    return NeuContainer(
      depth: NeuDepth.inset,
      radius: AppRadius.md,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(
            LucideIcons.minus,
            value > min,
            () => onChanged(value - 1),
            'Decrease',
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          btn(
            LucideIcons.plus,
            max == null || value < max!,
            () => onChanged(value + 1),
            'Increase',
          ),
        ],
      ),
    );
  }
}
