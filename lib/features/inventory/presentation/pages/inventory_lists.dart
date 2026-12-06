import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/entities/inventory_entities.dart';
import '../../domain/usecases/inventory_usecases.dart';
import '../bloc/lookup_cubit.dart';
import '../bloc/paged_cubit.dart';
import '../widgets/inv_widgets.dart';
import '../widgets/inventory_forms.dart';
import '../widgets/inventory_format.dart';
import '../widgets/page_helpers.dart';
import '../widgets/paged_list_view.dart';

// ------------------------------------------------------------ movements
class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    this.showIngredient = true,
  });
  final StockMovement movement;
  final bool showIngredient;

  @override
  Widget build(BuildContext context) {
    final m = movement;
    final out = (double.tryParse(m.quantity) ?? 0) < 0 || m.type.isOut;
    final color = out ? AppColors.dangerDark : AppColors.successDark;
    return InvTile(
      title: showIngredient ? m.ingredientName : movementLabel(m.type),
      subtitle: showIngredient
          ? '${movementLabel(m.type)} · ${m.warehouseName}'
          : m.warehouseName,
      caption: [
        fmtDateTime(m.createdAt),
        m.createdBy,
        m.note,
      ].where((e) => e.isNotEmpty).join(' · '),
      leading: out ? LucideIcons.arrowUpRight : LucideIcons.arrowDownLeft,
      trailing: Text(
        '${fmtQty(m.quantity)} ${m.unitShort}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
      ),
    );
  }
}

class MovementsPage extends StatefulWidget {
  const MovementsPage({super.key});
  @override
  State<MovementsPage> createState() => _MovementsPageState();
}

class _MovementsPageState extends State<MovementsPage> {
  late final String? _branch = context.branchId;
  MovementType? _type;
  late final PagedCubit<StockMovement> _cubit = PagedCubit(
    (p, _) => sl<GetStockMovements>()(page: p, branchId: _branch, type: _type),
  );

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InvScaffold(
    title: 'Stock movements',
    body: PagedListView<StockMovement>(
      cubit: _cubit,
      emptyIcon: LucideIcons.history,
      emptyTitle: 'No movements',
      header: SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: const Text('All'),
                selected: _type == null,
                onSelected: (_) => _set(null),
              ),
            ),
            for (final t in MovementType.values.where(
              (t) => t != MovementType.unknown,
            ))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(movementLabel(t)),
                  selected: _type == t,
                  onSelected: (_) => _set(t),
                ),
              ),
          ],
        ),
      ),
      itemBuilder: (c, m) => MovementTile(movement: m),
    ),
  );

  void _set(MovementType? t) {
    setState(() => _type = t);
    _cubit.load();
  }
}

// ---------------------------------------------------------- adjustments
class AdjustmentsPage extends StatefulWidget {
  const AdjustmentsPage({super.key});
  @override
  State<AdjustmentsPage> createState() => _AdjustmentsPageState();
}

class _AdjustmentsPageState extends State<AdjustmentsPage> {
  late final String? _branch = context.branchId;
  late final LookupCubit _lookup = sl<LookupCubit>()..load(branchId: _branch);
  late final PagedCubit<StockAdjustment> _cubit = PagedCubit(
    (p, _) => sl<GetAdjustments>()(page: p, branchId: _branch),
  );

  @override
  void dispose() {
    _lookup.close();
    _cubit.close();
    super.dispose();
  }

  Future<void> _add() async {
    if (!ensureLookupReady(context, _lookup.state) || _branch == null) return;
    final ok = await showFormSheet(
      context,
      (_) => AdjustmentForm(lookup: _lookup.state, branchId: _branch),
    );
    if (ok) _cubit.load();
  }

  @override
  Widget build(BuildContext context) => InvScaffold(
    title: 'Stock adjustments',
    fab: context.access.canOperate
        ? FloatingActionButton.extended(
            onPressed: _add,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Adjust'),
          )
        : null,
    body: PagedListView<StockAdjustment>(
      cubit: _cubit,
      emptyIcon: LucideIcons.slidersHorizontal,
      emptyTitle: 'No adjustments yet',
      emptyMessage:
          'Corrections, damaged or expired stock will be listed here.',
      itemBuilder: (c, a) {
        final neg = a.difference.startsWith('-');
        return InvTile(
          title: a.ingredientName,
          subtitle: '${adjustmentTypeLabel(a.type)} · ${reasonLabel(a.reason)}',
          caption: [
            a.warehouseName,
            fmtDateTime(a.createdAt),
            a.createdBy,
          ].where((e) => e.isNotEmpty).join(' · '),
          leading: LucideIcons.slidersHorizontal,
          badges: [
            StatusPill(
              '${fmtQty(a.previousQuantity)} → ${fmtQty(a.newQuantity)} ${a.unitShort}',
            ),
          ],
          trailing: Text(
            fmtQty(a.difference),
            style: Theme.of(c).textTheme.titleMedium?.copyWith(
              color: neg ? AppColors.dangerDark : AppColors.successDark,
            ),
          ),
        );
      },
    ),
  );
}

// ------------------------------------------------- wastage / consumption
class UsageListPage extends StatefulWidget {
  const UsageListPage({super.key, required this.kind});
  final UsageKind kind;
  @override
  State<UsageListPage> createState() => _UsageListPageState();
}

class _UsageListPageState extends State<UsageListPage> {
  late final String? _branch = context.branchId;
  late final LookupCubit _lookup = sl<LookupCubit>()..load(branchId: _branch);
  bool get _waste => widget.kind == UsageKind.wastage;
  late final PagedCubit<StockUsage> _cubit = PagedCubit(
    (p, _) => _waste
        ? sl<GetWastages>()(page: p, branchId: _branch)
        : sl<GetConsumptions>()(page: p, branchId: _branch),
  );

  @override
  void dispose() {
    _lookup.close();
    _cubit.close();
    super.dispose();
  }

  Future<void> _add() async {
    if (!ensureLookupReady(context, _lookup.state) || _branch == null) return;
    final ok = await showFormSheet(
      context,
      (_) => UsageForm(
        kind: widget.kind,
        lookup: _lookup.state,
        branchId: _branch,
      ),
    );
    if (ok) _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.currency;
    return InvScaffold(
      title: _waste ? 'Kitchen wastage' : 'Stock usage',
      fab: context.access.canOperate
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(LucideIcons.plus),
              label: Text(_waste ? 'Record wastage' : 'Record usage'),
            )
          : null,
      body: BlocBuilder<LookupCubit, LookupState>(
        bloc: _lookup,
        builder: (context, l) => PagedListView<StockUsage>(
          cubit: _cubit,
          emptyIcon: _waste ? LucideIcons.trash2 : LucideIcons.utensils,
          emptyTitle: _waste ? 'No wastage recorded' : 'No usage recorded',
          emptyMessage: _waste
              ? 'Spoiled or thrown-away stock appears here.'
              : 'Stock used outside orders (staff meals, prep) appears here.',
          itemBuilder: (c, u) {
            final ing = l.ingredient(u.ingredientId);
            final unit = ing?.unitShort ?? '';
            return InvTile(
              title: ing?.name ?? 'Ingredient',
              subtitle: _waste && u.reason.isNotEmpty
                  ? u.reason
                  : l.warehouse(u.warehouseId)?.name,
              caption: [
                if (_waste) l.warehouse(u.warehouseId)?.name ?? '',
                fmtDateTime(u.createdAt),
                if (u.note.isNotEmpty) u.note,
              ].where((e) => e.isNotEmpty).join(' · '),
              leading: _waste ? LucideIcons.trash2 : LucideIcons.utensils,
              badges: [
                StatusPill(
                  'Cost ${fmtMoney((double.tryParse(u.unitCost) ?? 0) * (double.tryParse(u.quantity) ?? 0) == 0 ? '0' : ((double.tryParse(u.unitCost) ?? 0) * (double.tryParse(u.quantity) ?? 0)).toStringAsFixed(2), currency)}',
                  tone: PillTone.neutral,
                ),
              ],
              trailing: Text(
                '${fmtQty(u.quantity)} $unit',
                style: Theme.of(c).textTheme.titleMedium,
              ),
            );
          },
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- ingredients
class IngredientsPage extends StatefulWidget {
  const IngredientsPage({super.key});
  @override
  State<IngredientsPage> createState() => _IngredientsPageState();
}

class _IngredientsPageState extends State<IngredientsPage> {
  late final LookupCubit _lookup = sl<LookupCubit>()
    ..load(branchId: context.branchId);
  late final PagedCubit<Ingredient> _cubit = PagedCubit(
    (p, q) => sl<GetIngredients>()(page: p, search: q),
  );

  @override
  void dispose() {
    _lookup.close();
    _cubit.close();
    super.dispose();
  }

  Future<void> _edit([Ingredient? i]) async {
    if (!ensureLookupReady(context, _lookup.state)) return;
    final ok = await showFormSheet(
      context,
      (_) => IngredientForm(lookup: _lookup.state, ingredient: i),
    );
    if (ok) _cubit.load();
  }

  Future<void> _delete(Ingredient i) async {
    if (!await confirmAction(
      context,
      title: 'Delete ${i.name}?',
      message: 'Ingredients used in recipes or stock cannot be deleted.',
    )) {
      return;
    }
    if (!mounted) return;
    if (await runAction(
      context,
      () => sl<DeleteIngredient>()(i.id),
      success: 'Deleted',
    )) {
      _cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.access.canManageCatalog;
    final currency = context.currency;
    return InvScaffold(
      title: 'Ingredients',
      showBranch: false,
      fab: canManage
          ? FloatingActionButton.extended(
              onPressed: _edit,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Ingredient'),
            )
          : null,
      body: BlocBuilder<LookupCubit, LookupState>(
        bloc: _lookup,
        builder: (context, l) => PagedListView<Ingredient>(
          cubit: _cubit,
          searchHint: 'Search name or SKU',
          emptyIcon: LucideIcons.carrot,
          emptyTitle: 'No ingredients yet',
          emptyMessage: 'Add ingredients to track stock and build recipes.',
          itemBuilder: (c, i) => InvTile(
            title: i.name,
            subtitle:
                '${i.sku} · ${l.categories.where((x) => x.id == i.categoryId).firstOrNull?.name ?? ''}',
            caption:
                'Cost ${fmtMoney(i.costPerUnit, currency)} / ${i.unitShort} · Reorder at ${fmtQty(i.reorderLevel)}',
            leading: LucideIcons.carrot,
            badges: [
              if (i.isPerishable)
                const StatusPill('Perishable', tone: PillTone.info),
              if (i.status != 'active')
                const StatusPill('Inactive', tone: PillTone.danger),
            ],
            onTap: canManage ? () => _edit(i) : null,
            menu: canManage
                ? {'Edit': () => _edit(i), 'Delete': () => _delete(i)}
                : null,
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------- units & categories
class UnitsPage extends StatefulWidget {
  const UnitsPage({super.key});
  @override
  State<UnitsPage> createState() => _UnitsPageState();
}

class _UnitsPageState extends State<UnitsPage> {
  late final PagedCubit<IngredientUnit> _cubit = PagedCubit(
    (p, q) => sl<GetUnits>()(page: p, search: q),
  );

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _edit([IngredientUnit? u]) async {
    if (await showFormSheet(context, (_) => UnitForm(unit: u))) _cubit.load();
  }

  Future<void> _delete(IngredientUnit u) async {
    if (!await confirmAction(
      context,
      title: 'Delete ${u.name}?',
      message: 'Units used by ingredients cannot be deleted.',
    )) {
      return;
    }
    if (!mounted) return;
    if (await runAction(
      context,
      () => sl<DeleteUnit>()(u.id),
      success: 'Deleted',
    )) {
      _cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.access.canManageCatalog;
    return InvScaffold(
      title: 'Units',
      showBranch: false,
      fab: canManage
          ? FloatingActionButton.extended(
              onPressed: _edit,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Unit'),
            )
          : null,
      body: PagedListView<IngredientUnit>(
        cubit: _cubit,
        searchHint: 'Search units',
        emptyIcon: LucideIcons.ruler,
        emptyTitle: 'No units yet',
        emptyMessage: 'Add units like kg, litre or piece.',
        itemBuilder: (c, u) => InvTile(
          title: u.name,
          subtitle: u.shortName,
          leading: LucideIcons.ruler,
          onTap: canManage ? () => _edit(u) : null,
          menu: canManage
              ? {'Edit': () => _edit(u), 'Delete': () => _delete(u)}
              : null,
        ),
      ),
    );
  }
}

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});
  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  late final PagedCubit<IngredientCategory> _cubit = PagedCubit(
    (p, q) => sl<GetCategories>()(page: p, search: q),
  );

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _edit([IngredientCategory? cat]) async {
    if (await showFormSheet(context, (_) => CategoryForm(category: cat))) {
      _cubit.load();
    }
  }

  Future<void> _delete(IngredientCategory cat) async {
    if (!await confirmAction(
      context,
      title: 'Delete ${cat.name}?',
      message: 'Categories with ingredients cannot be deleted.',
    )) {
      return;
    }
    if (!mounted) return;
    if (await runAction(
      context,
      () => sl<DeleteCategory>()(cat.id),
      success: 'Deleted',
    )) {
      _cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.access.canManageCatalog;
    return InvScaffold(
      title: 'Ingredient categories',
      showBranch: false,
      fab: canManage
          ? FloatingActionButton.extended(
              onPressed: _edit,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Category'),
            )
          : null,
      body: PagedListView<IngredientCategory>(
        cubit: _cubit,
        searchHint: 'Search categories',
        emptyIcon: LucideIcons.tags,
        emptyTitle: 'No categories yet',
        itemBuilder: (c, cat) => InvTile(
          title: cat.name,
          subtitle: cat.description,
          leading: LucideIcons.tags,
          onTap: canManage ? () => _edit(cat) : null,
          menu: canManage
              ? {'Edit': () => _edit(cat), 'Delete': () => _delete(cat)}
              : null,
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ warehouses
class WarehousesPage extends StatefulWidget {
  const WarehousesPage({super.key});
  @override
  State<WarehousesPage> createState() => _WarehousesPageState();
}

class _WarehousesPageState extends State<WarehousesPage> {
  late final String? _branch = context.branchId;
  late final PagedCubit<Warehouse> _cubit = PagedCubit(
    (p, q) => sl<GetWarehouses>()(page: p, branchId: _branch, search: q),
  );

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _edit([Warehouse? w]) async {
    final branches = context.read<BranchCubit>().state.branches;
    if (await showFormSheet(
      context,
      (_) => WarehouseForm(
        branches: branches,
        warehouse: w,
        defaultBranchId: _branch,
      ),
    )) {
      _cubit.load();
    }
  }

  Future<void> _delete(Warehouse w) async {
    if (!await confirmAction(
      context,
      title: 'Delete ${w.name}?',
      message: 'Warehouses that hold stock cannot be deleted.',
    )) {
      return;
    }
    if (!mounted) return;
    if (await runAction(
      context,
      () => sl<DeleteWarehouse>()(w.id),
      success: 'Deleted',
    )) {
      _cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.access.canManageWarehouses;
    return InvScaffold(
      title: 'Warehouses',
      fab: canManage
          ? FloatingActionButton.extended(
              onPressed: _edit,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Warehouse'),
            )
          : null,
      body: PagedListView<Warehouse>(
        cubit: _cubit,
        searchHint: 'Search warehouses',
        emptyIcon: LucideIcons.warehouse,
        emptyTitle: 'No warehouses yet',
        emptyMessage: 'Warehouses hold your ingredient stock.',
        itemBuilder: (c, w) => InvTile(
          title: w.name,
          subtitle: [
            w.branchName,
            w.address,
          ].where((e) => e.isNotEmpty).join(' · '),
          caption: w.inchargeName == null
              ? null
              : 'In charge: ${w.inchargeName}',
          leading: LucideIcons.warehouse,
          badges: [
            if (w.isDefaultSale)
              const StatusPill('Default for sales', tone: PillTone.success),
            if (w.status != 'active')
              const StatusPill('Inactive', tone: PillTone.danger),
          ],
          onTap: canManage ? () => _edit(w) : null,
          menu: canManage
              ? {'Edit': () => _edit(w), 'Delete': () => _delete(w)}
              : null,
        ),
      ),
    );
  }
}
