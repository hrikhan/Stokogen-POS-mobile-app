import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/table_entities.dart';
import '../table_form_cubit.dart';

/// Create (table == null) or edit. Returns `true` when saved.
Future<bool?> showTableSheet(
  BuildContext context, {
  required String branchId,
  DiningTable? table,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => BlocProvider(
    create: (_) => sl<TableFormCubit>(param1: branchId),
    child: _Form(table: table),
  ),
);

class _Form extends StatefulWidget {
  const _Form({this.table});
  final DiningTable? table;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _number = TextEditingController(text: widget.table?.number);
  late final _capacity = TextEditingController(
    text: widget.table?.capacity.toString() ?? '4',
  );
  late TableLocation _location = widget.table?.location ?? TableLocation.indoor;

  @override
  void dispose() {
    _number.dispose();
    _capacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.table != null;
    return BlocConsumer<TableFormCubit, TableFormState>(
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
              editing ? 'Edit table' : 'New table',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _number,
              label: 'Table number',
              hint: 'T1',
            ),
            const SizedBox(height: AppSpacing.md),
            NeuTextField(
              controller: _capacity,
              label: 'Capacity (seats)',
              keyboardType: TextInputType.number,
              errorText: s.error,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Location',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontSize: 14),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final l in TableLocation.values)
                  ChoiceChip(
                    label: Text(l.label),
                    selected: _location == l,
                    showCheckmark: false,
                    selectedColor: AppColors.brand,
                    labelStyle: TextStyle(
                      color: _location == l ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _location = l),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            NeuButton(
              label: editing ? 'Save changes' : 'Create table',
              loading: s.busy,
              onPressed: () => context.read<TableFormCubit>().submit(
                _number.text,
                _capacity.text,
                _location,
                tableId: widget.table?.id,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
