import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/menu_entities.dart';
import '../menu_access.dart';
import '../menu_cubit.dart';
import '../promotions_cubit.dart';
import '../widgets/menu_item_card.dart';
import 'category_form_sheet.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branch = context.watch<BranchCubit>().state.selected;
    if (branch == null) return const Scaffold(body: SkeletonList());
    return MultiBlocProvider(
      key: ValueKey(branch.id),
      providers: [
        BlocProvider(create: (_) => sl<MenuCubit>(param1: branch.id)..load()),
        BlocProvider(
          create: (_) => sl<PromotionsCubit>(param1: branch.id)..load(),
        ),
      ],
      child: _MenuView(currency: branch.currencyCode),
    );
  }
}

class _MenuView extends StatelessWidget {
  const _MenuView({required this.currency});
  final String currency;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final canEdit = canEditMenu(user);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Menu'),
          actions: [
            if (canEdit)
              IconButton(
                tooltip: 'New category',
                icon: const Icon(LucideIcons.folderPlus),
                onPressed: () => _editCategory(context),
              ),
            const BranchChip(),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Items'),
              Tab(text: 'Combos'),
              Tab(text: 'Offers'),
            ],
          ),
        ),
        floatingActionButton: canEdit
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.white,
                icon: const Icon(LucideIcons.plus),
                label: const Text('Add item'),
                onPressed: () async {
                  final saved = await context.push<bool>('/menu/item-form');
                  if (saved == true && context.mounted) {
                    context.read<MenuCubit>().refresh();
                  }
                },
              )
            : null,
        body: BlocListener<MenuCubit, MenuState>(
          listenWhen: (p, c) => c.toast != null && p.toast != c.toast,
          listener: (c, s) => showAppSnack(c, s.toast!, error: true),
          child: TabBarView(
            children: [
              _ItemsTab(currency: currency, canEdit: canEdit),
              _CombosTab(currency: currency),
              const _OffersTab(),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _editCategory(
  BuildContext context, {
  MenuCategory? category,
}) async {
  final cubit = context.read<MenuCubit>();
  final saved = await showCategorySheet(
    context,
    category: category,
    branchId: cubit.branchId,
  );
  if (saved == true) cubit.refresh();
}

class _ItemsTab extends StatelessWidget {
  const _ItemsTab({required this.currency, required this.canEdit});
  final String currency;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MenuCubit, MenuState>(
      builder: (context, s) {
        final cubit = context.read<MenuCubit>();
        if (s.status == MenuStatus.loading || s.status == MenuStatus.initial) {
          return const SkeletonList();
        }
        if (s.status == MenuStatus.error) {
          return ErrorState(message: s.error ?? '', onRetry: cubit.load);
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: NeuTextField(
                hint: 'Search items or SKU',
                prefixIcon: LucideIcons.search,
                onChanged: cubit.search,
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: [
                  _CatChip(
                    label: 'All',
                    selected: s.selectedCategoryId == null,
                    onTap: () => cubit.selectCategory(null),
                  ),
                  for (final c in s.categories)
                    _CatChip(
                      label: c.name,
                      dim: !c.isActive,
                      selected: s.selectedCategoryId == c.id,
                      onTap: () => cubit.selectCategory(c.id),
                      onLongPress: canEdit
                          ? () => _editCategory(context, category: c)
                          : null,
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: cubit.refresh,
                child: s.visibleItems.isEmpty
                    ? ListView(
                        children: [
                          SizedBox(
                            height: 360,
                            child: EmptyState(
                              title: s.items.isEmpty
                                  ? 'No menu items yet'
                                  : 'No matching items',
                              message: s.items.isEmpty
                                  ? (canEdit
                                        ? 'Tap "Add item" to create the first one.'
                                        : 'Ask a manager to add items.')
                                  : 'Try another search or category.',
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          96,
                        ),
                        itemCount: s.visibleItems.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (_, i) {
                          final item = s.visibleItems[i];
                          return MenuItemCard(
                            item: item,
                            currency: currency,
                            canEdit: canEdit,
                            updating: s.updatingIds.contains(item.id),
                            onToggle: () => cubit.toggleAvailability(item),
                            onTap: () async {
                              await context.push('/menu/item/${item.id}');
                              if (context.mounted) cubit.refresh();
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CatChip extends StatelessWidget {
  const _CatChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.onLongPress,
    this.dim = false,
  });
  final String label;
  final bool selected;
  final bool dim;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.sm),
    child: GestureDetector(
      onLongPress: onLongPress,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.brand,
        labelStyle: TextStyle(
          color: selected
              ? Colors.white
              : (dim ? AppColors.muted : AppColors.ink),
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => onTap(),
      ),
    ),
  );
}

class _CombosTab extends StatelessWidget {
  const _CombosTab({required this.currency});
  final String currency;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PromotionsCubit, PromotionsState>(
    builder: (context, s) {
      if (s.status == PromoStatus.loading) return const SkeletonList();
      if (s.status == PromoStatus.error) {
        return ErrorState(
          message: s.error ?? '',
          onRetry: () => context.read<PromotionsCubit>().load(refresh: true),
        );
      }
      if (s.combos.isEmpty) {
        return const EmptyState(
          icon: LucideIcons.layers,
          title: 'No combo meals',
          message: 'Combos created on the portal appear here.',
        );
      }
      return RefreshIndicator(
        onRefresh: () => context.read<PromotionsCubit>().load(refresh: true),
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: s.combos.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, i) {
            final c = s.combos[i];
            return NeuContainer(
              depth: NeuDepth.raisedSm,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        moneyText(c.comboPrice, currency),
                        style: const TextStyle(
                          color: AppColors.brandStrong,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (c.lines.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      c.lines
                          .map(
                            (l) =>
                                '${l.quantity}× ${l.itemName}${l.variantName == null ? '' : ' (${l.variantName})'}',
                          )
                          .join(' · '),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  StatusPill(
                    !c.isActive
                        ? 'Hidden'
                        : (c.isAvailable ? 'Available' : 'Sold out'),
                    tone: !c.isActive
                        ? PillTone.neutral
                        : (c.isAvailable ? PillTone.success : PillTone.danger),
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

class _OffersTab extends StatelessWidget {
  const _OffersTab();

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PromotionsCubit, PromotionsState>(
    builder: (context, s) {
      if (s.status == PromoStatus.loading) return const SkeletonList();
      if (s.status == PromoStatus.error) {
        return ErrorState(
          message: s.error ?? '',
          onRetry: () => context.read<PromotionsCubit>().load(refresh: true),
        );
      }
      if (s.offers.isEmpty) {
        return const EmptyState(
          icon: LucideIcons.tag,
          title: 'No offers',
          message: 'Discounts created on the portal appear here.',
        );
      }
      final now = DateTime.now();
      return RefreshIndicator(
        onRefresh: () => context.read<PromotionsCubit>().load(refresh: true),
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: s.offers.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (_, i) {
            final o = s.offers[i];
            final running = o.isRunningAt(now);
            final value = o.type == OfferType.percent
                ? '${double.tryParse(o.discountValue)?.toStringAsFixed(0)}% off'
                : '${o.discountValue} off';
            return NeuContainer(
              depth: NeuDepth.raisedSm,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          o.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        value,
                        style: const TextStyle(
                          color: AppColors.brandStrong,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (o.code != null)
                        StatusPill(o.code!, icon: LucideIcons.ticket),
                      StatusPill(
                        running ? 'Running' : 'Inactive',
                        tone: running ? PillTone.success : PillTone.neutral,
                      ),
                      if (o.minOrderAmount != null &&
                          (double.tryParse(o.minOrderAmount!) ?? 0) > 0)
                        StatusPill(
                          'Min ${o.minOrderAmount}',
                          tone: PillTone.info,
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}
