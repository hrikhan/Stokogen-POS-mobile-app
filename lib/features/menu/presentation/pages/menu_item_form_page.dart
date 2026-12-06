import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/menu_entities.dart';
import '../../domain/menu_usecases.dart';
import '../menu_edit_cubit.dart';

/// Create (item == null) or edit an item. Pops `true` when saved/deleted.
class MenuItemFormPage extends StatelessWidget {
  const MenuItemFormPage({super.key, this.item});
  final MenuItem? item;

  @override
  Widget build(BuildContext context) {
    final branch = context.read<BranchCubit>().state.selected!;
    return BlocProvider(
      create: (_) => sl<MenuEditCubit>(param1: branch.id),
      child: _Form(
        item: item,
        branchId: branch.id,
        currency: branch.currencyCode,
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({
    required this.item,
    required this.branchId,
    required this.currency,
  });
  final MenuItem? item;
  final String branchId;
  final String currency;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _name = TextEditingController(text: widget.item?.name);
  late final _sku = TextEditingController(text: widget.item?.sku);
  late final _desc = TextEditingController(text: widget.item?.description);
  late final _prep = TextEditingController(
    text: widget.item?.preparationTime?.toString(),
  );
  final _price = TextEditingController();
  late bool _available = widget.item?.isAvailable ?? true;
  late bool _active = widget.item?.isActive ?? true;
  late bool _featured = widget.item?.isFeatured ?? false;
  String? _categoryId;
  List<MenuCategory> _cats = const [];
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.item?.categoryId;
    sl<GetMenuCategories>()(widget.branchId).then((r) {
      if (!mounted) return;
      r.fold(
        (f) => setState(() => _loadError = f.message),
        (c) => setState(() {
          _cats = c;
          if (_categoryId == null && c.isNotEmpty) _categoryId = c.first.id;
        }),
      );
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _sku, _desc, _prep, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() => context.read<MenuEditCubit>().saveItem(
    MenuItemDraft(
      name: _name.text.trim(),
      sku: _sku.text.trim(),
      categoryId: _categoryId ?? '',
      description: _desc.text.trim(),
      preparationTime: int.tryParse(_prep.text.trim()),
      isAvailable: _available,
      isActive: _active,
      isFeatured: _featured,
      basePrice: widget.item == null ? _price.text.trim() : null,
    ),
    itemId: widget.item?.id,
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return BlocConsumer<MenuEditCubit, MenuEditState>(
      listenWhen: (p, c) => c.done,
      listener: (c, s) => c.pop(true),
      builder: (context, s) => Scaffold(
        appBar: AppBar(title: Text(editing ? 'Edit item' : 'New item')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            if (s.error != null || _loadError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Text(
                  s.error ?? _loadError!,
                  style: const TextStyle(color: AppColors.dangerDark),
                ),
              ),
            NeuTextField(controller: _name, label: 'Name'),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(controller: _sku, label: 'SKU (unique)'),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Category',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontSize: 14),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeuContainer(
              depth: NeuDepth.inset,
              radius: AppRadius.md,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _cats.any((c) => c.id == _categoryId)
                      ? _categoryId
                      : null,
                  hint: const Text('Select a category'),
                  items: [
                    for (final c in _cats)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(controller: _desc, label: 'Description (optional)'),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _prep,
              label: 'Preparation time (minutes)',
              keyboardType: TextInputType.number,
            ),
            if (!editing) ...[
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _price,
                label:
                    'Price${widget.currency.isEmpty ? '' : ' (${widget.currency})'}',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Available today'),
              subtitle: const Text('Off = sold out'),
              value: _available,
              onChanged: (v) => setState(() => _available = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Visible for ordering'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Featured'),
              value: _featured,
              onChanged: (v) => setState(() => _featured = v),
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuButton(
              label: editing ? 'Save changes' : 'Create item',
              loading: s.busy,
              onPressed: _save,
            ),
            if (editing) ...[
              const SizedBox(height: AppSpacing.md),
              NeuButton(
                label: 'Delete item',
                style: NeuButtonStyle.secondary,
                onPressed: s.busy ? null : () => _delete(context),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<MenuEditCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete item?'),
        content: const Text('It will be removed from the menu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) cubit.deleteItem(widget.item!.id);
  }
}
