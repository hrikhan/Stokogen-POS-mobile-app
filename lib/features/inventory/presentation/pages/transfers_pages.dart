import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/inventory_entities.dart';
import '../../domain/entities/inventory_inputs.dart';
import '../../domain/usecases/inventory_usecases.dart';
import '../bloc/lookup_cubit.dart';
import '../bloc/paged_cubit.dart';
import '../widgets/inv_widgets.dart';
import '../widgets/inventory_forms.dart';
import '../widgets/inventory_format.dart';
import '../widgets/page_helpers.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/submit_scope.dart';

/// Branch-to-branch stock transfers (AppDestination.transfers).
class TransfersPage extends StatefulWidget {
  const TransfersPage({super.key});
  @override
  State<TransfersPage> createState() => _TransfersPageState();
}

class _TransfersPageState extends State<TransfersPage> {
  // Transfers span branches, so load warehouses of every branch for names.
  late final LookupCubit _lookup = sl<LookupCubit>()..load();
  late final PagedCubit<BranchTransfer> _cubit = PagedCubit(
    (p, _) => sl<GetTransfers>()(page: p),
  );

  @override
  void dispose() {
    _lookup.close();
    _cubit.close();
    super.dispose();
  }

  Future<void> _create() async {
    final ok = await context.push<bool>('/inventory/transfers/new');
    if (ok == true) {
      _cubit.load();
    }
  }

  Future<void> _complete(BranchTransfer t) async {
    if (!await confirmAction(
      context,
      title: 'Complete ${t.transferNo}?',
      message:
          'Stock moves immediately and a completed transfer cannot be deleted.',
      action: 'Complete',
    )) {
      return;
    }
    if (!mounted) return;
    if (await runAction(
      context,
      () => sl<CompleteTransfer>()(t.id),
      success: 'Transfer completed',
    )) {
      _cubit.load();
    }
  }

  Future<void> _delete(BranchTransfer t) async {
    if (!await confirmAction(
      context,
      title: 'Delete ${t.transferNo}?',
      message: 'This draft will be removed.',
    )) {
      return;
    }
    if (!mounted) return;
    if (await runAction(
      context,
      () => sl<DeleteTransfer>()(t.id),
      success: 'Deleted',
    )) {
      _cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canOperate = context.access.canOperate;
    return InvScaffold(
      title: 'Transfers',
      showBranch: false,
      fab: canOperate
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(LucideIcons.plus),
              label: const Text('New transfer'),
            )
          : null,
      body: BlocBuilder<LookupCubit, LookupState>(
        bloc: _lookup,
        builder: (context, l) => PagedListView<BranchTransfer>(
          cubit: _cubit,
          emptyIcon: LucideIcons.arrowLeftRight,
          emptyTitle: 'No transfers yet',
          emptyMessage: 'Move stock between warehouses and branches.',
          itemBuilder: (c, t) {
            final draft = t.status == TransferStatus.draft;
            final from = l.warehouse(t.fromWarehouseId)?.name ?? 'Source';
            final to = l.warehouse(t.toWarehouseId)?.name ?? 'Destination';
            return InvTile(
              title: t.transferNo,
              subtitle: '$from → $to',
              caption:
                  '${t.date} · ${t.items.length} item${t.items.length == 1 ? '' : 's'}${t.notes.isEmpty ? '' : ' · ${t.notes}'}',
              leading: LucideIcons.arrowLeftRight,
              badges: [
                StatusPill(
                  draft
                      ? 'Draft'
                      : (t.status == TransferStatus.completed
                            ? 'Completed'
                            : 'Other'),
                  tone: draft ? PillTone.warning : PillTone.success,
                ),
              ],
              menu: draft && canOperate
                  ? {'Complete': () => _complete(t), 'Delete': () => _delete(t)}
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class _ItemRow {
  _ItemRow();
  String? ingredientId;
  final qty = TextEditingController();
  String? ingredientError;
  String? qtyError;
}

/// Create a transfer: from/to warehouse, date, items, draft or complete now.
class TransferFormPage extends StatefulWidget {
  const TransferFormPage({super.key});
  @override
  State<TransferFormPage> createState() => _TransferFormPageState();
}

class _TransferFormPageState extends State<TransferFormPage> {
  late final LookupCubit _lookup = sl<LookupCubit>()..load();
  String? _fromBranch, _fromWh, _toBranch, _toWh;
  DateTime _date = DateTime.now();
  final _notes = TextEditingController();
  final _rows = [_ItemRow()];
  bool _complete = false;
  final _err = <String, String>{};

  @override
  void dispose() {
    _lookup.close();
    _notes.dispose();
    for (final r in _rows) {
      r.qty.dispose();
    }
    super.dispose();
  }

  /// Distinct branches derived from the warehouses the user can see.
  Map<String, String> _branches(LookupState l) => {
    for (final w in l.warehouses.where((w) => w.status == 'active'))
      w.branchId: w.branchName.isEmpty ? 'Branch' : w.branchName,
  };

  bool _validate() {
    _err.clear();
    if (_fromWh == null) {
      _err['fromWh'] = 'Choose the source warehouse';
    }
    if (_toWh == null) {
      _err['toWh'] = 'Choose the destination warehouse';
    }
    if (_fromWh != null && _fromWh == _toWh) {
      _err['toWh'] = 'Source and destination must differ';
    }
    final seen = <String>{};
    for (final r in _rows) {
      r.ingredientError = r.ingredientId == null
          ? 'Choose an ingredient'
          : (seen.add(r.ingredientId!) ? null : 'Already added');
      r.qtyError = isValidDecimal(r.qty.text)
          ? null
          : 'Enter a quantity above 0';
    }
    setState(() {});
    return _err.isEmpty &&
        _rows.every((r) => r.ingredientError == null && r.qtyError == null);
  }

  @override
  Widget build(BuildContext context) {
    return InvScaffold(
      title: 'New transfer',
      showBranch: false,
      body: BlocBuilder<LookupCubit, LookupState>(
        bloc: _lookup,
        builder: (context, l) {
          if (l.status == LookupStatus.loading) {
            return const SkeletonList(count: 4, itemHeight: 90);
          }
          if (l.status == LookupStatus.error) {
            return ErrorState(
              message: l.error ?? 'Could not load data.',
              onRetry: _lookup.load,
            );
          }
          final branches = _branches(l);
          return SubmitScope(
            builder: (context, busy, submit) => ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                Text('From', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                NeuDropdown<String>(
                  label: 'Branch',
                  items: branches.keys.toList(),
                  value: _fromBranch,
                  labelOf: (id) => branches[id] ?? '',
                  onChanged: (v) => setState(() {
                    _fromBranch = v;
                    _fromWh = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                WarehousePicker(
                  label: 'Warehouse',
                  lookup: l,
                  branchId: _fromBranch,
                  value: _fromWh,
                  error: _err['fromWh'],
                  onChanged: (v) => setState(() => _fromWh = v),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('To', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                NeuDropdown<String>(
                  label: 'Branch',
                  items: branches.keys.toList(),
                  value: _toBranch,
                  labelOf: (id) => branches[id] ?? '',
                  onChanged: (v) => setState(() {
                    _toBranch = v;
                    _toWh = null;
                  }),
                ),
                const SizedBox(height: AppSpacing.md),
                WarehousePicker(
                  label: 'Warehouse',
                  lookup: l,
                  branchId: _toBranch,
                  value: _toWh,
                  error: _err['toWh'],
                  onChanged: (v) => setState(() => _toWh = v),
                ),
                const SizedBox(height: AppSpacing.xl),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.calendar),
                  title: const Text('Transfer date'),
                  subtitle: Text(DateFormat('EEE, d MMM yyyy').format(_date)),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 30),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (d != null) {
                      setState(() => _date = d);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Items',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _rows.add(_ItemRow())),
                      icon: const Icon(LucideIcons.plus, size: 18),
                      label: const Text('Add item'),
                    ),
                  ],
                ),
                for (var i = 0; i < _rows.length; i++) ...[
                  NeuContainer(
                    depth: NeuDepth.raisedSm,
                    radius: AppRadius.lg,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      children: [
                        IngredientPicker(
                          lookup: l,
                          value: _rows[i].ingredientId,
                          error: _rows[i].ingredientError,
                          onChanged: (v) =>
                              setState(() => _rows[i].ingredientId = v),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: decimalField(
                                _rows[i].qty,
                                'Quantity',
                                hint: '0.000',
                                error: _rows[i].qtyError,
                              ),
                            ),
                            if (_rows.length > 1)
                              IconButton(
                                tooltip: 'Remove item',
                                icon: const Icon(
                                  LucideIcons.trash2,
                                  color: AppColors.danger,
                                ),
                                onPressed: () => setState(
                                  () => _rows.removeAt(i).qty.dispose(),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                NeuTextField(controller: _notes, label: 'Notes (optional)'),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Complete immediately'),
                  subtitle: Text(
                    _complete
                        ? 'Stock moves as soon as you save.'
                        : 'Saved as a draft; nothing moves yet.',
                  ),
                  value: _complete,
                  onChanged: (v) => setState(() => _complete = v),
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuButton(
                  label: _complete ? 'Save and complete' : 'Save draft',
                  icon: LucideIcons.check,
                  loading: busy,
                  onPressed: () {
                    if (!_validate()) {
                      return;
                    }
                    submit(
                      () => sl<CreateTransfer>()(
                        TransferInput(
                          fromBranchId:
                              _fromBranch ?? l.warehouse(_fromWh!)!.branchId,
                          fromWarehouseId: _fromWh!,
                          toBranchId:
                              _toBranch ?? l.warehouse(_toWh!)!.branchId,
                          toWarehouseId: _toWh!,
                          date: DateFormat('yyyy-MM-dd').format(_date),
                          complete: _complete,
                          notes: _notes.text.trim(),
                          items: [
                            for (final r in _rows)
                              TransferItem(
                                ingredientId: r.ingredientId!,
                                quantity: r.qty.text.trim(),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
