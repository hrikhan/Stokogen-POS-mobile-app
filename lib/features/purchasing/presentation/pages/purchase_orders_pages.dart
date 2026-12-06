import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../bloc/base_cubits.dart';
import '../bloc/purchasing_cubits.dart';
import '../purchasing_access.dart';
import '../widgets/common.dart';

/// Purchase order list (tab root, or filtered by supplier).
class PurchaseOrdersPage extends StatelessWidget {
  const PurchaseOrdersPage({super.key, this.supplierId});
  final String? supplierId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PoListCubit(
      sl<PurchasingUseCases>(),
      branchId: selectedBranchId(context),
      supplierId: supplierId,
    )..load(),
    child: const _PoListView(),
  );
}

class _PoListView extends StatelessWidget {
  const _PoListView();

  @override
  Widget build(BuildContext context) {
    final access = PurchasingAccess.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Purchase orders')),
      floatingActionButton: access.canWrite
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.plus),
              label: const Text('New order'),
              onPressed: () async {
                final saved = await context.push<bool>(
                  '/purchasing/orders/new',
                );
                if (saved == true && context.mounted) {
                  context.read<PoListCubit>().load();
                }
              },
            )
          : null,
      body: PagedBody<PoListCubit, PurchaseOrder>(
        emptyTitle: 'No purchase orders',
        emptyMessage: 'Orders you place with suppliers will appear here.',
        emptyIcon: LucideIcons.fileText,
        header: const _StatusFilter(),
        itemBuilder: (context, po) => _PoTile(po),
      ),
    );
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PoListCubit>();
    return BlocBuilder<PoListCubit, PagedState<PurchaseOrder>>(
      buildWhen: (a, b) => false,
      builder: (context, _) => SizedBox(
        height: 52,
        child: StatefulBuilder(
          builder: (context, setState) => ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            children: [
              for (final s in <PoStatus?>[null, ...PoStatus.values])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(s?.label ?? 'All'),
                    selected: cubit.status == s,
                    onSelected: (_) {
                      cubit.setStatus(s);
                      setState(() {});
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PoTile extends StatelessWidget {
  const _PoTile(this.po);
  final PurchaseOrder po;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: AppRadius.lgAll,
    onTap: () async {
      await context.push('/purchasing/orders/${po.id}');
      if (context.mounted) context.read<PoListCubit>().refresh();
    },
    child: NeuContainer(
      depth: NeuDepth.raisedSm,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  po.number,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusPill(po.status.label, tone: poTone(po.status)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${po.supplierName} · ${po.warehouseName}',
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text(
                po.purchaseDate,
                style: const TextStyle(color: AppColors.muted),
              ),
              const Spacer(),
              StatusPill(
                po.paymentStatus.isEmpty
                    ? '—'
                    : po.paymentStatus.replaceAll('_', ' '),
                tone: payTone(po.paymentStatus),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                fmtMoney(context, po.payable),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

// =============================================================== detail

class PurchaseOrderDetailPage extends StatelessWidget {
  const PurchaseOrderDetailPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final uc = sl<PurchasingUseCases>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => PoDetailCubit(uc, id)..load()),
        BlocProvider(
          create: (_) => PaymentListCubit(uc, purchaseOrderId: id)..load(),
        ),
        BlocProvider(
          create: (_) =>
              GrnListCubit(uc, branchId: null, purchaseId: id)..load(),
        ),
      ],
      child: OpListener<PoDetailCubit, PurchaseOrder>(child: _PoDetail(id)),
    );
  }
}

class _PoDetail extends StatelessWidget {
  const _PoDetail(this.id);
  final String id;

  Future<void> _refreshAll(BuildContext context) async {
    context.read<PoDetailCubit>().reload();
    context.read<PaymentListCubit>().refresh();
    context.read<GrnListCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final access = PurchasingAccess.of(context);
    final po = context.select((PoDetailCubit c) => c.state.data);
    final busy = context.select((PoDetailCubit c) => c.state.busy);

    return Scaffold(
      appBar: AppBar(
        title: Text(po?.number ?? 'Purchase order'),
        actions: [
          if (po != null && access.canWrite && po.status != PoStatus.received)
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(LucideIcons.pencil),
              onPressed: () async {
                final saved = await context.push<bool>(
                  '/purchasing/orders/$id/edit',
                );
                if (saved == true && context.mounted) _refreshAll(context);
              },
            ),
          if (po != null && access.canWrite && po.canDelete)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(LucideIcons.trash2, color: AppColors.danger),
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Delete order?',
                  message: 'This purchase order will be removed.',
                  action: 'Delete',
                  danger: true,
                );
                if (ok && context.mounted) {
                  context.read<PoDetailCubit>().delete();
                }
              },
            ),
        ],
      ),
      body: LoadBody<PoDetailCubit, PurchaseOrder>(
        builder: (context, po) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SectionCard(
              title: po.supplierName,
              trailing: StatusPill(po.status.label, tone: poTone(po.status)),
              child: Column(
                children: [
                  InfoRow('Warehouse', po.warehouseName),
                  InfoRow('Order date', po.purchaseDate),
                  if (po.expectedDate != null)
                    InfoRow('Expected', po.expectedDate!),
                  if (po.notes.isNotEmpty) InfoRow('Notes', po.notes),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionCard(
              title: 'Items',
              child: Column(
                children: [
                  for (final i in po.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  i.ingredientName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${fmtQty(i.quantity, i.unit)} × ${fmtMoney(context, i.unitPrice)}',
                                  style: const TextStyle(
                                    color: AppColors.inkSoft,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'Received ${fmtQty(i.receivedQuantity, i.unit)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: i.remaining <= 0
                                        ? AppColors.successDark
                                        : AppColors.warningDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            fmtMoney(context, i.totalPrice),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionCard(
              title: 'Totals',
              trailing: StatusPill(
                po.paymentStatus.isEmpty
                    ? '—'
                    : po.paymentStatus.replaceAll('_', ' '),
                tone: payTone(po.paymentStatus),
              ),
              child: Column(
                children: [
                  InfoRow('Subtotal', fmtMoney(context, po.subtotal)),
                  InfoRow('Discount', '-${fmtMoney(context, po.discount)}'),
                  InfoRow('Tax', fmtMoney(context, po.tax)),
                  InfoRow('Shipping', fmtMoney(context, po.shipping)),
                  const Divider(),
                  InfoRow('Payable', fmtMoney(context, po.payable), bold: true),
                  InfoRow('Paid', fmtMoney(context, po.paid)),
                  InfoRow(
                    'Due',
                    fmtMoney(context, po.due.toStringAsFixed(2)),
                    bold: true,
                    color: po.due > 0
                        ? AppColors.dangerDark
                        : AppColors.successDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            ..._actions(context, po, access, busy),
            const SizedBox(height: AppSpacing.lg),
            const _PoPayments(),
            const SizedBox(height: AppSpacing.lg),
            const _PoReceipts(),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(
    BuildContext context,
    PurchaseOrder po,
    PurchasingAccess access,
    bool busy,
  ) {
    final out = <Widget>[];
    if (access.canReceive && po.status.canReceive) {
      out.add(
        NeuButton(
          label: 'Receive goods',
          icon: LucideIcons.packageCheck,
          onPressed: () async {
            final done = await context.push<bool>(
              '/purchasing/orders/${po.id}/receive',
            );
            if (done == true && context.mounted) _refreshAll(context);
          },
        ),
      );
    }
    if (access.canWrite &&
        po.due > 0 &&
        po.status != PoStatus.draft &&
        po.status != PoStatus.cancelled) {
      out.add(const SizedBox(height: AppSpacing.md));
      out.add(
        NeuButton(
          label: 'Add payment',
          icon: LucideIcons.banknote,
          style: NeuButtonStyle.secondary,
          onPressed: () async {
            final done = await context.push<bool>(
              '/purchasing/payments/new?po_id=${po.id}&due=${po.due.toStringAsFixed(2)}',
            );
            if (done == true && context.mounted) _refreshAll(context);
          },
        ),
      );
    }
    if (access.canWrite && po.status == PoStatus.draft) {
      out.add(const SizedBox(height: AppSpacing.md));
      out.add(
        NeuButton(
          label: 'Mark as ordered',
          icon: LucideIcons.send,
          style: NeuButtonStyle.secondary,
          loading: busy,
          onPressed: () =>
              context.read<PoDetailCubit>().setStatus(PoStatus.ordered),
        ),
      );
    }
    if (access.canWrite &&
        (po.status == PoStatus.draft || po.status == PoStatus.ordered)) {
      out.add(const SizedBox(height: AppSpacing.md));
      out.add(
        NeuButton(
          label: 'Cancel order',
          icon: LucideIcons.ban,
          style: NeuButtonStyle.secondary,
          onPressed: () async {
            final ok = await confirmDialog(
              context,
              title: 'Cancel order?',
              message: 'The order will be marked as cancelled.',
              action: 'Cancel order',
              danger: true,
            );
            if (ok && context.mounted) {
              context.read<PoDetailCubit>().setStatus(PoStatus.cancelled);
            }
          },
        ),
      );
    }
    return out;
  }
}

class _PoPayments extends StatelessWidget {
  const _PoPayments();

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PaymentListCubit, PagedState<SupplierPayment>>(
    builder: (context, s) => SectionCard(
      title: 'Payments',
      child: s.status == PagedStatus.loading
          ? const SkeletonBox(height: 48)
          : s.items.isEmpty
          ? const Text('No payments yet.')
          : Column(
              children: [
                for (final p in s.items)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      LucideIcons.banknote,
                      color: p.isVoid ? AppColors.muted : AppColors.successDark,
                    ),
                    title: Text(
                      fmtMoney(context, p.amount),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: p.isVoid
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      '${p.date} · ${p.method.label}${p.isVoid ? ' · VOID' : ''}',
                    ),
                  ),
              ],
            ),
    ),
  );
}

class _PoReceipts extends StatelessWidget {
  const _PoReceipts();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<GrnListCubit, PagedState<GoodsReceipt>>(
        builder: (context, s) => SectionCard(
          title: 'Goods received',
          child: s.status == PagedStatus.loading
              ? const SkeletonBox(height: 48)
              : s.items.isEmpty
              ? const Text('Nothing received yet.')
              : Column(
                  children: [
                    for (final g in s.items)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          LucideIcons.packageCheck,
                          color: AppColors.brand,
                        ),
                        title: Text(g.grnNo),
                        subtitle: Text(
                          '${g.receivedDate} · ${g.items.length} item(s)',
                        ),
                        trailing: const Icon(
                          LucideIcons.chevronRight,
                          size: 18,
                        ),
                        onTap: () => context.push('/purchasing/grn/${g.id}'),
                      ),
                  ],
                ),
        ),
      );
}

// ================================================================= form

class PurchaseOrderFormPage extends StatelessWidget {
  const PurchaseOrderFormPage({super.key, this.editId});
  final String? editId;

  @override
  Widget build(BuildContext context) {
    final branch = selectedBranchId(context);
    if (branch == null) {
      return const Scaffold(body: EmptyState(title: 'Select a branch first'));
    }
    return BlocProvider(
      create: (_) => PoFormCubit(
        sl<PurchasingUseCases>(),
        branchId: branch,
        editId: editId,
      )..load(),
      child: OpListener<PoFormCubit, PoFormData>(
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              editId == null ? 'New purchase order' : 'Edit purchase order',
            ),
          ),
          body: LoadBody<PoFormCubit, PoFormData>(
            builder: (context, data) => _PoForm(data: data, branchId: branch),
          ),
        ),
      ),
    );
  }
}

class _Line {
  _Line(this.ref, {String qty = '1', String price = ''})
    : qty = TextEditingController(text: qty),
      price = TextEditingController(
        text: price.isEmpty ? ref.costPerUnit : price,
      );
  final IngredientRef ref;
  final TextEditingController qty;
  final TextEditingController price;

  double get total =>
      (double.tryParse(qty.text) ?? 0) * (double.tryParse(price.text) ?? 0);
  void dispose() {
    qty.dispose();
    price.dispose();
  }
}

class _PoForm extends StatefulWidget {
  const _PoForm({required this.data, required this.branchId});
  final PoFormData data;
  final String branchId;

  @override
  State<_PoForm> createState() => _PoFormState();
}

class _PoFormState extends State<_PoForm> {
  late final PurchaseOrder? ex = widget.data.existing;
  String? _supplier;
  String? _warehouse;
  late String _date = ex?.purchaseDate ?? isoDate(DateTime.now());
  String? _expected;
  late PoStatus _status = ex?.status ?? PoStatus.ordered;
  late final _discount = TextEditingController(text: ex?.discount ?? '0.00');
  late final _tax = TextEditingController(text: ex?.tax ?? '0.00');
  late final _shipping = TextEditingController(text: ex?.shipping ?? '0.00');
  late final _paid = TextEditingController();
  late final _notes = TextEditingController(text: ex?.notes);
  final List<_Line> _lines = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _supplier = ex?.supplierId;
    _warehouse =
        ex?.warehouseId ??
        (widget.data.warehouses.length == 1
            ? widget.data.warehouses.first.id
            : null);
    _expected = ex?.expectedDate;
    for (final i in ex?.items ?? const <PoItem>[]) {
      final ref =
          widget.data.ingredients
              .where((r) => r.id == i.ingredientId)
              .firstOrNull ??
          IngredientRef(
            id: i.ingredientId,
            name: i.ingredientName,
            unit: i.unit,
            costPerUnit: i.unitPrice,
          );
      _lines.add(_Line(ref, qty: i.quantity, price: i.unitPrice));
    }
  }

  @override
  void dispose() {
    for (final c in [_discount, _tax, _shipping, _paid, _notes]) {
      c.dispose();
    }
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  double get _subtotal => _lines.fold(0, (a, l) => a + l.total);
  double get _payable =>
      _subtotal -
      (double.tryParse(_discount.text) ?? 0) +
      (double.tryParse(_tax.text) ?? 0) +
      (double.tryParse(_shipping.text) ?? 0);

  Future<void> _addIngredient() async {
    final picked = await showModalBottomSheet<IngredientRef>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => _IngredientPicker(
        all: widget.data.ingredients
            .where((r) => !_lines.any((l) => l.ref.id == r.id))
            .toList(),
      ),
    );
    if (picked != null) setState(() => _lines.add(_Line(picked)));
  }

  String _money(String s) => (double.tryParse(s) ?? 0).toStringAsFixed(2);

  void _submit() {
    String? err;
    if (_supplier == null) {
      err = 'Select a supplier.';
    } else if (_warehouse == null) {
      err = 'Select a warehouse.';
    } else if (_lines.isEmpty) {
      err = 'Add at least one ingredient.';
    } else if (_lines.any((l) => (double.tryParse(l.qty.text) ?? 0) <= 0)) {
      err = 'Every quantity must be greater than 0.';
    } else if (_lines.any((l) => (double.tryParse(l.price.text) ?? -1) < 0)) {
      err = 'Enter a valid unit price for every item.';
    }
    setState(() => _error = err);
    if (err != null) return;

    context.read<PoFormCubit>().submit(
      PoDraft(
        id: ex?.id,
        branchId: widget.branchId,
        warehouseId: _warehouse!,
        supplierId: _supplier!,
        purchaseDate: _date,
        expectedDate: _expected,
        status: _status,
        discount: _money(_discount.text),
        tax: _money(_tax.text),
        shipping: _money(_shipping.text),
        paidAmount: ex == null ? _money(_paid.text) : null,
        notes: _notes.text.trim(),
        items: [
          for (final l in _lines)
            PoLineDraft(
              ingredientId: l.ref.id,
              name: l.ref.name,
              unit: l.ref.unit,
              quantity: (double.parse(l.qty.text)).toStringAsFixed(3),
              unitPrice: _money(l.price.text),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select((PoFormCubit c) => c.state.busy);
    final editableStatus =
        ex == null ||
        ex!.status == PoStatus.draft ||
        ex!.status == PoStatus.ordered;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        NeuDropdown<String>(
          label: 'Supplier',
          value: _supplier,
          items: [
            for (final s in widget.data.suppliers)
              DropdownMenuItem(value: s.id, child: Text(s.name)),
          ],
          onChanged: (v) => setState(() => _supplier = v),
        ),
        const SizedBox(height: AppSpacing.lg),
        NeuDropdown<String>(
          label: 'Warehouse',
          value: _warehouse,
          items: [
            for (final w in widget.data.warehouses)
              DropdownMenuItem(value: w.id, child: Text(w.name)),
          ],
          onChanged: (v) => setState(() => _warehouse = v),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: DateField(
                label: 'Order date',
                value: _date,
                onChanged: (v) => setState(() => _date = v ?? _date),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: DateField(
                label: 'Expected',
                value: _expected,
                clearable: true,
                onChanged: (v) => setState(() => _expected = v),
              ),
            ),
          ],
        ),
        if (editableStatus) ...[
          const SizedBox(height: AppSpacing.lg),
          NeuDropdown<PoStatus>(
            label: 'Status',
            value: _status,
            items: [
              for (final s in [PoStatus.draft, PoStatus.ordered])
                DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (v) => setState(() => _status = v ?? _status),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: Text(
                'Items',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: _addIngredient,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: const Text('Add'),
            ),
          ],
        ),
        if (_lines.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text('No ingredients added yet.'),
          ),
        for (final l in _lines)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: NeuContainer(
              depth: NeuDepth.raisedSm,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.ref.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () => setState(() {
                          _lines.remove(l);
                          l.dispose();
                        }),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: NeuTextField(
                          controller: l.qty,
                          hint:
                              'Qty${l.ref.unit.isEmpty ? '' : ' (${l.ref.unit})'}',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: NeuTextField(
                          controller: l.price,
                          hint: 'Unit price',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(
                        fmtMoney(context, l.total),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: NeuTextField(
                controller: _discount,
                label: 'Discount',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: NeuTextField(
                controller: _tax,
                label: 'Tax',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        NeuTextField(
          controller: _shipping,
          label: 'Shipping charge',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
        if (ex == null) ...[
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _paid,
            label: 'Paid now (optional)',
            hint: '0.00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        NeuTextField(
          controller: _notes,
          label: 'Notes',
          prefixIcon: LucideIcons.stickyNote,
        ),
        const SizedBox(height: AppSpacing.xl),
        SectionCard(
          child: Column(
            children: [
              InfoRow('Subtotal', fmtMoney(context, _subtotal)),
              InfoRow('Payable', fmtMoney(context, _payable), bold: true),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(_error!, style: const TextStyle(color: AppColors.dangerDark)),
        ],
        const SizedBox(height: AppSpacing.lg),
        NeuButton(
          label: ex == null ? 'Create order' : 'Save changes',
          icon: LucideIcons.check,
          loading: busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _IngredientPicker extends StatefulWidget {
  const _IngredientPicker({required this.all});
  final List<IngredientRef> all;

  @override
  State<_IngredientPicker> createState() => _IngredientPickerState();
}

class _IngredientPickerState extends State<_IngredientPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.all
        .where((r) => r.name.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: NeuTextField(
                  hint: 'Search ingredients',
                  prefixIcon: LucideIcons.search,
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(title: 'No ingredients found')
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (c, i) => ListTile(
                          title: Text(list[i].name),
                          subtitle: Text(
                            '${list[i].unit} · cost ${list[i].costPerUnit}',
                          ),
                          onTap: () => Navigator.pop(c, list[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
