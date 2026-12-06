import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/menu_entities.dart';
import '../item_detail_cubit.dart';
import '../menu_access.dart';
import '../menu_edit_cubit.dart';

class MenuItemDetailPage extends StatelessWidget {
  const MenuItemDetailPage({super.key, required this.itemId});
  final String itemId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ItemDetailCubit>(param1: itemId)..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final canEdit = canEditMenu(context.select((AuthBloc b) => b.state.user));
    final currency = context.select(
      (BranchCubit b) => b.state.selected?.currencyCode ?? '',
    );

    return BlocBuilder<ItemDetailCubit, ItemDetailState>(
      builder: (context, s) {
        final item = s.item;
        return Scaffold(
          appBar: AppBar(
            title: Text(item?.name ?? 'Item'),
            actions: [
              if (canEdit && item != null)
                IconButton(
                  tooltip: 'Edit item',
                  icon: const Icon(LucideIcons.pencil),
                  onPressed: () async {
                    final saved = await context.push<bool>(
                      '/menu/item-form',
                      extra: item,
                    );
                    if (saved == true && context.mounted) {
                      context.read<ItemDetailCubit>().load();
                    }
                  },
                ),
            ],
          ),
          body: s.loading && item == null
              ? const SkeletonList(count: 4, itemHeight: 110)
              : item == null
              ? ErrorState(
                  message: s.error ?? '',
                  onRetry: context.read<ItemDetailCubit>().load,
                )
              : RefreshIndicator(
                  onRefresh: context.read<ItemDetailCubit>().load,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      _Header(item: item),
                      const SizedBox(height: AppSpacing.lg),
                      _Section(
                        title: 'Variants & prices',
                        empty: 'No variants yet. Add a price on the portal.',
                        children: [
                          for (final v in item.variants)
                            _Row(
                              title: v.name + (v.isDefault ? ' · default' : ''),
                              subtitle: v.sku,
                              trailing: moneyText(v.finalPrice, currency),
                              strike:
                                  v.discountPrice != null &&
                                      (double.tryParse(v.discountPrice!) ?? 0) >
                                          0
                                  ? moneyText(v.basePrice, currency)
                                  : null,
                              muted: !v.isAvailable,
                              onEdit: canEdit
                                  ? () => _editPrice(context, v)
                                  : null,
                            ),
                        ],
                      ),
                      _Section(
                        title: 'Add-ons',
                        empty: 'No add-ons.',
                        children: [
                          for (final a in item.addons)
                            _Row(
                              title: a.name,
                              subtitle: 'Max ${a.maxQuantity}',
                              trailing: '+ ${moneyText(a.price, currency)}',
                              muted: !a.isAvailable,
                            ),
                        ],
                      ),
                      for (final g in item.modifierGroups)
                        _Section(
                          title:
                              '${g.name}${g.isRequired ? ' (required)' : ''}',
                          subtitle: g.maxSelect == 0
                              ? 'Choose any'
                              : 'Choose ${g.minSelect}–${g.maxSelect}',
                          empty: 'No options.',
                          children: [
                            for (final o in g.options)
                              _Row(
                                title:
                                    o.name + (o.isDefault ? ' · default' : ''),
                                trailing:
                                    (double.tryParse(o.extraPrice) ?? 0) > 0
                                    ? '+ ${moneyText(o.extraPrice, currency)}'
                                    : 'Free',
                                muted: !o.isAvailable,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Future<void> _editPrice(BuildContext context, MenuVariant v) async {
    final branchId = context.read<BranchCubit>().state.selected!.id;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => BlocProvider(
        create: (_) => sl<MenuEditCubit>(param1: branchId),
        child: _PriceDialog(variant: v),
      ),
    );
    if (saved == true && context.mounted) {
      context.read<ItemDetailCubit>().load();
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context) => NeuContainer(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.imageUrl != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: ClipRRect(
              borderRadius: AppRadius.mdAll,
              child: Image.network(
                item.imageUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        Text(item.name, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          '${item.categoryName} · SKU ${item.sku}',
          style: const TextStyle(color: AppColors.muted),
        ),
        if (item.description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(item.description),
        ],
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            StatusPill(
              item.isAvailable ? 'Available' : 'Sold out',
              tone: item.isAvailable ? PillTone.success : PillTone.danger,
            ),
            if (!item.isActive) const StatusPill('Hidden'),
            if (item.isFeatured)
              const StatusPill(
                'Featured',
                tone: PillTone.warning,
                icon: LucideIcons.star,
              ),
            if (item.preparationTime != null)
              StatusPill(
                '${item.preparationTime} min',
                tone: PillTone.info,
                icon: LucideIcons.timer,
              ),
          ],
        ),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.children,
    required this.empty,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final String empty;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (subtitle != null)
          Text(
            subtitle!,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        const SizedBox(height: AppSpacing.sm),
        if (children.isEmpty)
          Text(empty, style: const TextStyle(color: AppColors.muted))
        else
          ...children,
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.trailing,
    this.subtitle,
    this.strike,
    this.muted = false,
    this.onEdit,
  });
  final String title;
  final String? subtitle;
  final String trailing;
  final String? strike;
  final bool muted;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: NeuContainer(
      depth: NeuDepth.raisedSm,
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Opacity(
        opacity: muted ? 0.5 : 1,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  trailing,
                  style: const TextStyle(
                    color: AppColors.brandStrong,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (strike != null)
                  Text(
                    strike!,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
              ],
            ),
            if (onEdit != null)
              IconButton(
                tooltip: 'Edit price',
                icon: const Icon(LucideIcons.pencil, size: 18),
                onPressed: onEdit,
              ),
          ],
        ),
      ),
    ),
  );
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.variant});
  final MenuVariant variant;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final _base = TextEditingController(text: widget.variant.basePrice);
  late final _disc = TextEditingController(
    text: (double.tryParse(widget.variant.discountPrice ?? '') ?? 0) > 0
        ? widget.variant.discountPrice
        : '',
  );

  @override
  void dispose() {
    _base.dispose();
    _disc.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<MenuEditCubit, MenuEditState>(
    listenWhen: (p, c) => c.done,
    listener: (c, s) => Navigator.pop(c, true),
    builder: (context, s) => AlertDialog(
      title: Text('${widget.variant.name} price'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NeuTextField(
            controller: _base,
            label: 'Price',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.md),
          NeuTextField(
            controller: _disc,
            label: 'Discount price (optional)',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            errorText: s.error,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: s.busy
              ? null
              : () => context.read<MenuEditCubit>().updatePrice(
                  widget.variant.id,
                  basePrice: _base.text.trim(),
                  discountPrice: _disc.text.trim(),
                ),
          child: s.busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    ),
  );
}
