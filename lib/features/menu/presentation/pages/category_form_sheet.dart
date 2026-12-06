import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/menu_entities.dart';
import '../menu_edit_cubit.dart';

/// Returns `true` when something changed.
Future<bool?> showCategorySheet(
  BuildContext context, {
  MenuCategory? category,
  required String branchId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => BlocProvider(
      create: (_) => sl<MenuEditCubit>(param1: branchId),
      child: _CategoryForm(category: category),
    ),
  );
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({this.category});
  final MenuCategory? category;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name);
  late final _desc = TextEditingController(text: widget.category?.description);
  late bool _active = widget.category?.isActive ?? true;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.category != null;
    return BlocConsumer<MenuEditCubit, MenuEditState>(
      listenWhen: (p, c) => c.done,
      listener: (c, s) => Navigator.pop(c, true),
      builder: (context, s) => Padding(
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
              editing ? 'Edit category' : 'New category',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(controller: _name, label: 'Name', errorText: s.error),
            const SizedBox(height: AppSpacing.md),
            NeuTextField(controller: _desc, label: 'Description (optional)'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              subtitle: const Text(
                'Inactive categories cannot be ordered from',
              ),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: AppSpacing.sm),
            NeuButton(
              label: editing ? 'Save changes' : 'Create category',
              loading: s.busy,
              onPressed: () => context.read<MenuEditCubit>().saveCategory(
                MenuCategoryDraft(
                  name: _name.text.trim(),
                  description: _desc.text.trim(),
                  sortOrder: widget.category?.sortOrder ?? 0,
                  isActive: _active,
                ),
                categoryId: widget.category?.id,
              ),
            ),
            if (editing) ...[
              const SizedBox(height: AppSpacing.md),
              NeuButton(
                label: 'Delete category',
                style: NeuButtonStyle.secondary,
                onPressed: s.busy ? null : () => _confirmDelete(context),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final cubit = context.read<MenuEditCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete category?'),
        content: const Text('Its items are hidden too.'),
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
    if (ok == true) cubit.deleteCategory(widget.category!.id);
  }
}
