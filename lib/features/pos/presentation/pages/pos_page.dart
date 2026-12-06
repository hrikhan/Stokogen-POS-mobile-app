import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../../menu/domain/menu_entities.dart';
import '../../../orders/domain/money.dart';
import '../../../orders/domain/order_entities.dart';
import '../../domain/item_selection.dart';
import '../cart_cubit.dart';
import '../pos_menu_cubit.dart';
import '../widgets/cart_sheet.dart';
import '../widgets/item_sheet.dart';

/// Point of sale: browse the menu, build a cart, go to checkout.
/// With [editOrder] it edits that order's lines instead of starting a new one.
class PosPage extends StatelessWidget {
  const PosPage({super.key, this.editOrder, this.reservationId, this.tableId});
  final Order? editOrder;
  final String? reservationId;
  final String? tableId;

  @override
  Widget build(BuildContext context) {
    final branch = context.watch<BranchCubit>().state.selected;
    final branchId = editOrder?.branchId ?? branch?.id;
    if (branchId == null) return const Scaffold(body: SkeletonList());
    final userId = context.read<AuthBloc>().state.user?.id ?? '';
    final mainCart = editOrder == null
        ? sl<CartCubit>(instanceName: 'pos-cart')
        : null;
    // Never emit during build: reset the shared cart after this frame.
    if (mainCart != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        mainCart.ensureContext(branchId: branchId, userId: userId);
        if (reservationId != null) {
          mainCart.seatReservation(
            reservationId: reservationId!,
            tableId: tableId,
          );
        }
      });
    }

    return MultiBlocProvider(
      key: ValueKey('$branchId-${editOrder?.id}'),
      providers: [
        BlocProvider(create: (_) => sl<PosMenuCubit>(param1: branchId)..load()),
        if (mainCart != null)
          BlocProvider.value(value: mainCart)
        else
          BlocProvider(
            create: (_) =>
                sl<CartCubit>()..startEdit(editOrder!, userId: userId),
          ),
      ],
      child: _View(editing: editOrder != null),
    );
  }
}

class _View extends StatelessWidget {
  const _View({required this.editing});
  final bool editing;

  @override
  Widget build(BuildContext context) {
    final currency = context.select(
      (BranchCubit b) => b.state.selected?.currencyCode ?? '',
    );

    return BlocBuilder<PosMenuCubit, PosMenuState>(
      builder: (context, s) {
        final menu = context.read<PosMenuCubit>();
        final cart = context.read<CartCubit>();
        return Scaffold(
          appBar: AppBar(
            title: Text(editing ? 'Edit order' : 'POS'),
            actions: [if (!editing) const BranchChip()],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: NeuTextField(
                  hint: 'Search menu',
                  prefixIcon: LucideIcons.search,
                  onChanged: menu.search,
                ),
              ),
              if (s.status == PosMenuStatus.ready)
                SizedBox(
                  height: 46,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    children: [
                      _CatChip(
                        'All',
                        s.categoryId == null,
                        () => menu.selectCategory(null),
                      ),
                      for (final c in s.categories)
                        _CatChip(
                          c.name,
                          s.categoryId == c.id,
                          () => menu.selectCategory(c.id),
                        ),
                      if (s.combos.isNotEmpty)
                        _CatChip(
                          'Combos',
                          s.showingCombos,
                          () => menu.selectCategory(kCombosCategory),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: switch (s.status) {
                  PosMenuStatus.loading => const _GridSkeleton(),
                  PosMenuStatus.error => ErrorState(
                    message: s.error ?? '',
                    onRetry: menu.load,
                  ),
                  PosMenuStatus.ready => RefreshIndicator(
                    onRefresh: () => menu.load(refresh: true),
                    child: _Grid(state: s, currency: currency, cart: cart),
                  ),
                },
              ),
            ],
          ),
          bottomNavigationBar: _CartBar(currency: currency),
        );
      },
    );
  }
}

class _CatChip extends StatelessWidget {
  const _CatChip(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.sm),
    child: Center(
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: AppColors.brandSoft,
        labelStyle: TextStyle(
          color: selected ? AppColors.brandStrong : AppColors.inkSoft,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => onTap(),
      ),
    ),
  );
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) => GridView.builder(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(AppSpacing.lg),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 0.95,
    ),
    itemCount: 6,
    itemBuilder: (_, _) => const SkeletonBox(radius: AppRadius.lg),
  );
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.state,
    required this.currency,
    required this.cart,
  });
  final PosMenuState state;
  final String currency;
  final CartCubit cart;

  @override
  Widget build(BuildContext context) {
    final combos = state.showingCombos;
    final items = combos ? const <MenuItem>[] : state.visibleItems;
    final comboList = combos ? state.visibleCombos : const <Combo>[];
    final count = combos ? comboList.length : items.length;

    if (count == 0) {
      return ListView(
        children: [
          SizedBox(
            height: 360,
            child: EmptyState(
              icon: LucideIcons.utensils,
              title: state.query.isNotEmpty ? 'No matches' : 'Nothing here yet',
              message: state.query.isEmpty
                  ? 'This category has no items.'
                  : null,
            ),
          ),
        ],
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        96,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.92,
      ),
      itemCount: count,
      itemBuilder: (context, i) {
        if (combos) {
          final c = comboList[i];
          return _Tile(
            name: c.name,
            price: Money.parse(c.comboPrice).format(currency),
            imageUrl: c.imageUrl,
            soldOut: !(c.isAvailable && c.isActive),
            badge: 'Combo',
            onTap: () => _add(
              context,
              () => cart.addLine(comboLine(c)),
              c.name,
              c.isAvailable && c.isActive,
            ),
          );
        }
        final it = items[i];
        final from = it.fromPrice;
        return _Tile(
          name: it.name,
          price: from == null
              ? ''
              : '${it.variants.length > 1 ? 'from ' : ''}${Money.parse(from).format(currency)}',
          imageUrl: it.imageUrl,
          soldOut: !it.isOrderable,
          onTap: () async {
            if (!it.isOrderable) return _soldOut(context, it.name);
            if (ItemSelection.isQuickAdd(it)) {
              _add(
                context,
                () => cart.addLine(ItemSelection.initial(it).toLine(it)),
                it.name,
                true,
              );
              return;
            }
            final line = await showItemSheet(context, it, currency: currency);
            if (line != null) cart.addLine(line);
          },
        );
      },
    );
  }

  void _soldOut(BuildContext context, String name) =>
      showAppSnack(context, '$name is sold out right now.', error: true);

  void _add(BuildContext context, VoidCallback add, String name, bool ok) {
    if (!ok) return _soldOut(context, name);
    HapticFeedback.mediumImpact();
    add();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Added $name'),
          duration: const Duration(milliseconds: 700),
        ),
      );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.name,
    required this.price,
    required this.onTap,
    this.imageUrl,
    this.soldOut = false,
    this.badge,
  });
  final String name;
  final String price;
  final String? imageUrl;
  final bool soldOut;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$name $price${soldOut ? ', sold out' : ''}',
    child: InkWell(
      borderRadius: AppRadius.lgAll,
      onTap: onTap,
      child: Opacity(
        opacity: soldOut ? 0.5 : 1,
        child: NeuContainer(
          depth: NeuDepth.raisedSm,
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imageUrl != null && imageUrl!.isNotEmpty)
                        Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                          cacheWidth: 360,
                          errorBuilder: (_, _, _) => const _Placeholder(),
                          loadingBuilder: (_, child, p) =>
                              p == null ? child : const _Placeholder(),
                        )
                      else
                        const _Placeholder(),
                      if (badge != null)
                        Positioned(top: 6, left: 6, child: StatusPill(badge!)),
                      if (soldOut)
                        const Positioned(
                          top: 6,
                          right: 6,
                          child: StatusPill('Sold out', tone: PillTone.danger),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Text(
                price,
                style: const TextStyle(
                  color: AppColors.brandStrong,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.brandSoft,
    child: const Center(
      child: Icon(LucideIcons.utensils, color: AppColors.brand, size: 28),
    ),
  );
}

/// Sticky bar: item count, estimated total, opens the cart.
class _CartBar extends StatelessWidget {
  const _CartBar({required this.currency});
  final String currency;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, s) {
        if (s.isEmpty) return const SizedBox.shrink();
        final cart = context.read<CartCubit>();
        final branches = context.read<BranchCubit>().state;
        final vat =
            branches.branches
                .where((b) => b.id == s.branchId)
                .firstOrNull
                ?.vatPercent ??
            branches.selected?.vatPercent ??
            '0.00';
        final total = s.totals(vat).subtotal;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: InkWell(
              borderRadius: AppRadius.lgAll,
              onTap: () => showCartSheet(
                context,
                cart: cart,
                currency: currency,
                vat: vat,
                offers: context.read<PosMenuCubit>().state.runningOffers,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.lgAll,
                  gradient: const LinearGradient(
                    colors: [AppColors.brand, AppColors.brandStrong],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brand.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '${s.itemCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        s.isEditing ? 'Review changes' : 'View cart',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Text(
                      total.format(currency),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(LucideIcons.chevronUp, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
