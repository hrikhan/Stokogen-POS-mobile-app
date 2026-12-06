import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../bloc/purchasing_cubits.dart';
import '../purchasing_access.dart';
import '../widgets/common.dart';

/// Pick a menu item to edit its recipe.
class RecipesPage extends StatelessWidget {
  const RecipesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MenuItemPickerCubit(sl<PurchasingUseCases>(), selectedBranchId(context))
          ..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Recipes')),
      body: PagedBody<MenuItemPickerCubit, MenuItemRef>(
        emptyTitle: 'No menu items',
        emptyMessage: 'Create menu items first, then define their recipes.',
        emptyIcon: LucideIcons.utensils,
        bottomPadding: 24,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Builder(
            builder: (context) => NeuTextField(
              hint: 'Search menu items',
              prefixIcon: LucideIcons.search,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) =>
                  context.read<MenuItemPickerCubit>().setSearch(v),
            ),
          ),
        ),
        itemBuilder: (context, m) => InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: () => context.push(
            '/purchasing/recipes/${m.id}?name=${Uri.encodeComponent(m.name)}',
          ),
          child: NeuContainer(
            depth: NeuDepth.raisedSm,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                const Icon(LucideIcons.utensils, color: AppColors.brand),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    m.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class RecipeEditorPage extends StatelessWidget {
  const RecipeEditorPage({super.key, required this.menuItemId, this.name});
  final String menuItemId;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final uc = sl<PurchasingUseCases>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => RecipeCubit(uc, menuItemId)..load()),
        BlocProvider(create: (_) => IngredientsCubit(uc)..load()),
      ],
      child: OpListener<RecipeCubit, List<RecipeLine>>(
        popOnComplete: false,
        child: _RecipeEditor(menuItemId: menuItemId, name: name),
      ),
    );
  }
}

class _RecipeEditor extends StatelessWidget {
  const _RecipeEditor({required this.menuItemId, this.name});
  final String menuItemId;
  final String? name;

  Future<void> _edit(BuildContext context, {RecipeLine? line}) async {
    final ingredients =
        context.read<IngredientsCubit>().state.data ?? const <IngredientRef>[];
    final draft = await showModalBottomSheet<RecipeDraft>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RecipeSheet(
        menuItemId: menuItemId,
        ingredients: ingredients,
        line: line,
      ),
    );
    if (draft == null || !context.mounted) return;
    final cubit = context.read<RecipeCubit>();
    final ok = line == null
        ? await cubit.add(draft)
        : await cubit.update(draft);
    if (ok && context.mounted) showAppSnack(context, 'Recipe saved');
  }

  @override
  Widget build(BuildContext context) {
    final access = PurchasingAccess.of(context);
    final busy = context.select((RecipeCubit c) => c.state.busy);
    final ingredientsReady = context.select(
      (IngredientsCubit c) => c.state.data != null,
    );
    return Scaffold(
      appBar: AppBar(title: Text(name ?? 'Recipe')),
      floatingActionButton: access.canWrite && ingredientsReady
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Ingredient'),
              onPressed: busy ? null : () => _edit(context),
            )
          : null,
      body: LoadBody<RecipeCubit, List<RecipeLine>>(
        builder: (context, lines) {
          if (lines.isEmpty) {
            return ListView(
              children: const [
                SizedBox(
                  height: 360,
                  child: EmptyState(
                    icon: LucideIcons.soup,
                    title: 'No recipe yet',
                    message:
                        'Add the ingredients one portion uses so stock is deducted automatically on each sale.',
                  ),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              96,
            ),
            itemCount: lines.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (c, i) {
              final l = lines[i];
              return NeuContainer(
                depth: NeuDepth.raisedSm,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.ingredientName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            fmtQty(l.quantity, l.unit),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandStrong,
                            ),
                          ),
                          if (l.variantName != null)
                            StatusPill(l.variantName!, tone: PillTone.info),
                          if (l.note.isNotEmpty)
                            Text(
                              l.note,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (access.canWrite) ...[
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(LucideIcons.pencil, size: 18),
                        onPressed: () => _edit(context, line: l),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(
                          LucideIcons.trash2,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        onPressed: () async {
                          final ok = await confirmDialog(
                            context,
                            title: 'Remove ingredient?',
                            message: l.ingredientName,
                            action: 'Remove',
                            danger: true,
                          );
                          if (ok && context.mounted) {
                            context.read<RecipeCubit>().remove(l.id);
                          }
                        },
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _RecipeSheet extends StatefulWidget {
  const _RecipeSheet({
    required this.menuItemId,
    required this.ingredients,
    this.line,
  });
  final String menuItemId;
  final List<IngredientRef> ingredients;
  final RecipeLine? line;

  @override
  State<_RecipeSheet> createState() => _RecipeSheetState();
}

class _RecipeSheetState extends State<_RecipeSheet> {
  late String? _ingredient = widget.line?.ingredientId;
  late final _qty = TextEditingController(text: widget.line?.quantity ?? '');
  late final _note = TextEditingController(text: widget.line?.note);
  String? _error;

  @override
  void dispose() {
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final q = double.tryParse(_qty.text) ?? 0;
    if (_ingredient == null) {
      setState(() => _error = 'Select an ingredient.');
      return;
    }
    if (q <= 0) {
      setState(() => _error = 'Quantity must be greater than 0.');
      return;
    }
    Navigator.pop(
      context,
      RecipeDraft(
        id: widget.line?.id,
        menuItemId: widget.menuItemId,
        variantId: widget.line?.variantId,
        ingredientId: _ingredient!,
        quantity: q.toStringAsFixed(3),
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unit =
        widget.ingredients
            .where((i) => i.id == _ingredient)
            .firstOrNull
            ?.unit ??
        widget.line?.unit ??
        '';
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.line == null ? 'Add ingredient' : 'Edit ingredient',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuDropdown<String>(
              label: 'Ingredient',
              value: _ingredient,
              items: [
                for (final i in widget.ingredients)
                  DropdownMenuItem(
                    value: i.id,
                    child: Text(i.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              // The ingredient of an existing line cannot change (unique per item/variant).
              onChanged: widget.line == null
                  ? (v) => setState(() => _ingredient = v)
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _qty,
              label: unit.isEmpty
                  ? 'Quantity per portion'
                  : 'Quantity per portion ($unit)',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _note,
              label: 'Note',
              hint: 'e.g. 150 g patty',
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.dangerDark),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            NeuButton(label: 'Save', icon: LucideIcons.check, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
