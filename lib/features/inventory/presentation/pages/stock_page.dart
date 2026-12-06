import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/inventory_entities.dart';
import '../../domain/usecases/inventory_usecases.dart';
import '../bloc/lookup_cubit.dart';
import '../bloc/paged_cubit.dart';
import '../widgets/inv_widgets.dart';
import '../widgets/inventory_forms.dart';
import '../widgets/inventory_format.dart';
import '../widgets/page_helpers.dart';
import '../widgets/paged_list_view.dart';
import 'inventory_lists.dart';

/// Root of the "Stock" / "Inventory" tabs: all stock + low-stock, filter by warehouse.
class StockPage extends StatefulWidget {
  const StockPage({super.key});
  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  late final String? _branch = context.branchId;
  late final LookupCubit _lookup = sl<LookupCubit>()..load(branchId: _branch);
  String? _warehouseId;

  late final PagedCubit<StockItem> _all = PagedCubit(
    (p, q) => sl<GetStocks>()(
      page: p,
      branchId: _branch,
      warehouseId: _warehouseId,
      search: q,
    ),
  );
  late final PagedCubit<StockItem> _low = PagedCubit(
    (p, q) => sl<GetStocks>()(
      page: p,
      branchId: _branch,
      warehouseId: _warehouseId,
      search: q,
      lowStockOnly: true,
    ),
  );

  @override
  void dispose() {
    _lookup.close();
    _all.close();
    _low.close();
    super.dispose();
  }

  void _reload() {
    _all.load();
    _low.load();
  }

  Future<void> _addMenu() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.slidersHorizontal),
              title: const Text('Adjust stock'),
              onTap: () => Navigator.pop(c, 'adjust'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.trash2),
              title: const Text('Record wastage'),
              onTap: () => Navigator.pop(c, 'waste'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.utensils),
              title: const Text('Record usage'),
              onTap: () => Navigator.pop(c, 'use'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final ok = await openStockAction(context, choice, _lookup.state);
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final canOperate = context.access.canOperate;
    return DefaultTabController(
      length: 2,
      child: InvScaffold(
        title: 'Stock',
        bottom: const TabBar(
          tabs: [
            Tab(text: 'All stock'),
            Tab(text: 'Low stock'),
          ],
        ),
        actions: [
          if (canOperate)
            IconButton(
              tooltip: 'Adjust, waste or use',
              icon: const Icon(LucideIcons.plus),
              onPressed: _addMenu,
            ),
        ],
        body: BlocBuilder<LookupCubit, LookupState>(
          bloc: _lookup,
          builder: (context, l) {
            final chips = _WarehouseChips(
              warehouses: l.warehouses,
              selected: _warehouseId,
              onSelected: (id) {
                setState(() => _warehouseId = id);
                _reload();
              },
            );
            return TabBarView(
              children: [
                PagedListView<StockItem>(
                  cubit: _all,
                  searchHint: 'Search ingredient or SKU',
                  header: chips,
                  emptyIcon: LucideIcons.package,
                  emptyTitle: 'No stock yet',
                  emptyMessage:
                      'Stock appears after goods are received or adjusted.',
                  itemBuilder: (c, s) =>
                      StockTile(item: s, onTap: () => _openDetail(c, s)),
                ),
                PagedListView<StockItem>(
                  cubit: _low,
                  searchHint: 'Search ingredient or SKU',
                  header: chips,
                  emptyIcon: LucideIcons.circleCheck,
                  emptyTitle: 'Nothing is running low',
                  emptyMessage:
                      'Items at or below their reorder level show up here.',
                  itemBuilder: (c, s) =>
                      StockTile(item: s, onTap: () => _openDetail(c, s)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openDetail(BuildContext c, StockItem s) async {
    final changed = await c.push<bool>('/inventory/stock-detail', extra: s);
    if (changed == true) _reload();
  }
}

class _WarehouseChips extends StatelessWidget {
  const _WarehouseChips({
    required this.warehouses,
    required this.selected,
    required this.onSelected,
  });
  final List<Warehouse> warehouses;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    if (warehouses.length < 2) return const SizedBox.shrink();
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All warehouses'),
              selected: selected == null,
              onSelected: (_) => onSelected(null),
            ),
          ),
          for (final w in warehouses)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(w.name),
                selected: selected == w.id,
                onSelected: (_) => onSelected(w.id),
              ),
            ),
        ],
      ),
    );
  }
}

class StockTile extends StatelessWidget {
  const StockTile({super.key, required this.item, this.onTap});
  final StockItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InvTile(
    title: item.ingredientName,
    subtitle: '${item.warehouseName} · ${item.sku}',
    leading: item.isLowStock ? LucideIcons.triangleAlert : LucideIcons.package,
    badges: [
      if (item.isLowStock)
        const StatusPill(
          'Low stock',
          tone: PillTone.warning,
          icon: LucideIcons.triangleAlert,
        ),
    ],
    trailing: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          fmtQty(item.quantity),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: item.isLowStock ? AppColors.warningDark : null,
          ),
        ),
        Text(item.unitShort, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
    onTap: onTap,
  );
}

/// Opens adjust / wastage / usage forms. Returns true when saved.
Future<bool> openStockAction(
  BuildContext context,
  String kind,
  LookupState lookup, {
  StockItem? preset,
}) async {
  if (!ensureLookupReady(context, lookup)) return false;
  final branch = context.branchId;
  if (branch == null) return false;
  return showFormSheet(context, (_) {
    return switch (kind) {
      'adjust' => AdjustmentForm(
        lookup: lookup,
        branchId: branch,
        preset: preset,
      ),
      'waste' => UsageForm(
        kind: UsageKind.wastage,
        lookup: lookup,
        branchId: branch,
        preset: preset,
      ),
      _ => UsageForm(
        kind: UsageKind.consumption,
        lookup: lookup,
        branchId: branch,
        preset: preset,
      ),
    };
  });
}

/// One stock row: summary, quick actions, and its movement history.
class StockDetailPage extends StatefulWidget {
  const StockDetailPage({super.key, required this.item});
  final StockItem item;
  @override
  State<StockDetailPage> createState() => _StockDetailPageState();
}

class _StockDetailPageState extends State<StockDetailPage> {
  late final String? _branch = context.branchId;
  late final LookupCubit _lookup = sl<LookupCubit>()..load(branchId: _branch);
  bool _changed = false;
  late final PagedCubit<StockMovement> _moves = PagedCubit(
    (p, _) => sl<GetStockMovements>()(
      page: p,
      branchId: _branch,
      warehouseId: widget.item.warehouseId,
      ingredientId: widget.item.ingredientId,
    ),
  );

  @override
  void dispose() {
    _lookup.close();
    _moves.close();
    super.dispose();
  }

  Future<void> _act(String kind) async {
    final ok = await openStockAction(
      context,
      kind,
      _lookup.state,
      preset: widget.item,
    );
    if (ok) {
      _changed = true;
      _moves.load();
      if (mounted) {
        showAppSnack(
          context,
          'Saved. Pull back to the list to see the new quantity.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.item;
    final canOperate = context.access.canOperate;
    final currency = context.currency;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: InvScaffold(
        title: s.ingredientName,
        body: PagedListView<StockMovement>(
          cubit: _moves,
          emptyIcon: LucideIcons.history,
          emptyTitle: 'No movements yet',
          header: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: NeuContainer(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        fmtQty(s.quantity),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(s.unitShort),
                      ),
                      const Spacer(),
                      if (s.isLowStock)
                        const StatusPill(
                          'Low stock',
                          tone: PillTone.warning,
                          icon: LucideIcons.triangleAlert,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text('${s.warehouseName} · ${s.sku}'),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Avg cost ${fmtMoney(s.avgCost, currency)} / ${s.unitShort}   ·   Reorder at ${fmtQty(s.reorderLevel)}',
                  ),
                  if (canOperate) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(
                            LucideIcons.slidersHorizontal,
                            size: 16,
                          ),
                          label: const Text('Adjust'),
                          onPressed: () => _act('adjust'),
                        ),
                        ActionChip(
                          avatar: const Icon(LucideIcons.trash2, size: 16),
                          label: const Text('Wastage'),
                          onPressed: () => _act('waste'),
                        ),
                        ActionChip(
                          avatar: const Icon(LucideIcons.utensils, size: 16),
                          label: const Text('Usage'),
                          onPressed: () => _act('use'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          itemBuilder: (c, m) =>
              MovementTile(movement: m, showIngredient: false),
        ),
      ),
    );
  }
}
