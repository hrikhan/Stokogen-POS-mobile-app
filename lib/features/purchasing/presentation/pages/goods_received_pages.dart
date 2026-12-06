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

/// Goods received list (tab root).
class GoodsReceivedPage extends StatelessWidget {
  const GoodsReceivedPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => GrnListCubit(
      sl<PurchasingUseCases>(),
      branchId: selectedBranchId(context),
    )..load(),
    child: const _GrnListView(),
  );
}

class _GrnListView extends StatelessWidget {
  const _GrnListView();

  @override
  Widget build(BuildContext context) {
    final access = PurchasingAccess.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Goods received')),
      floatingActionButton: access.canReceive
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.packagePlus),
              label: const Text('Receive goods'),
              onPressed: () async {
                final done = await context.push<bool>('/purchasing/receive');
                if (done == true && context.mounted) {
                  context.read<GrnListCubit>().load();
                }
              },
            )
          : null,
      body: PagedBody<GrnListCubit, GoodsReceipt>(
        emptyTitle: 'Nothing received yet',
        emptyMessage:
            'Deliveries you receive against purchase orders appear here.',
        emptyIcon: LucideIcons.packageCheck,
        itemBuilder: (context, g) => InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: () => context.push('/purchasing/grn/${g.id}'),
          child: NeuContainer(
            depth: NeuDepth.raisedSm,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                const Icon(LucideIcons.packageCheck, color: AppColors.brand),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.grnNo,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text('${g.receivedDate} · ${g.items.length} item(s)'),
                    ],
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
    );
  }
}

class GrnDetailPage extends StatelessWidget {
  const GrnDetailPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => GrnDetailCubit(sl<PurchasingUseCases>(), id)..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Goods receipt')),
      body: LoadBody<GrnDetailCubit, GoodsReceipt>(
        builder: (context, g) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SectionCard(
              title: g.grnNo,
              child: Column(
                children: [
                  InfoRow('Received', g.receivedDate),
                  if (g.createdBy.isNotEmpty) InfoRow('By', g.createdBy),
                  if (g.notes.isNotEmpty) InfoRow('Notes', g.notes),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionCard(
              title: 'Items',
              child: Column(
                children: [
                  for (final i in g.items)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(i.productName),
                      subtitle: Text('@ ${fmtMoney(context, i.purchasePrice)}'),
                      trailing: Text(
                        fmtQty(i.receivedQuantity),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuButton(
              label: 'View purchase order',
              icon: LucideIcons.fileText,
              style: NeuButtonStyle.secondary,
              onPressed: () =>
                  context.push('/purchasing/orders/${g.purchaseId}'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Pick which PO to receive against.
class ReceivePickerPage extends StatelessWidget {
  const ReceivePickerPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        ReceivablePosCubit(sl<PurchasingUseCases>(), selectedBranchId(context))
          ..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Receive against order')),
      body: BlocBuilder<ReceivablePosCubit, LoadState<List<PurchaseOrder>>>(
        builder: (context, s) {
          if (s.status == LoadStatus.failure) {
            return ErrorState(
              message: s.error ?? 'Could not load orders.',
              onRetry: context.read<ReceivablePosCubit>().load,
            );
          }
          final list = s.data;
          if (list == null) return const SkeletonList();
          if (list.isEmpty) {
            return const EmptyState(
              title: 'No orders awaiting delivery',
              message:
                  'Only ordered or partly received orders can be received.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (c, i) {
              final po = list[i];
              return InkWell(
                borderRadius: AppRadius.lgAll,
                onTap: () async {
                  final done = await context.push<bool>(
                    '/purchasing/orders/${po.id}/receive',
                  );
                  if (done == true && context.mounted) {
                    Navigator.of(context).pop(true);
                  }
                },
                child: NeuContainer(
                  depth: NeuDepth.raisedSm,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              po.number,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text('${po.supplierName} · ${po.purchaseDate}'),
                          ],
                        ),
                      ),
                      StatusPill(po.status.label, tone: poTone(po.status)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}

// ================================================================ receive

class ReceiveGoodsPage extends StatelessWidget {
  const ReceiveGoodsPage({super.key, required this.purchaseId});
  final String purchaseId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ReceiveCubit(sl<PurchasingUseCases>(), purchaseId)..load(),
    child: OpListener<ReceiveCubit, PurchaseOrder>(
      child: Scaffold(
        appBar: AppBar(title: const Text('Receive goods')),
        body: LoadBody<ReceiveCubit, PurchaseOrder>(
          builder: (context, po) => _ReceiveForm(po: po),
        ),
      ),
    ),
  );
}

class _RecvLine {
  _RecvLine(this.item)
    : qty = TextEditingController(text: fmtQty(item.remaining)),
      price = TextEditingController(text: item.unitPrice);
  final PoItem item;
  final TextEditingController qty;
  final TextEditingController price;
}

class _ReceiveForm extends StatefulWidget {
  const _ReceiveForm({required this.po});
  final PurchaseOrder po;

  @override
  State<_ReceiveForm> createState() => _ReceiveFormState();
}

class _ReceiveFormState extends State<_ReceiveForm> {
  late final List<_RecvLine> _lines = [
    for (final i in widget.po.items)
      if (i.remaining > 0) _RecvLine(i),
  ];
  String _date = isoDate(DateTime.now());
  final _notes = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    for (final l in _lines) {
      l.qty.dispose();
      l.price.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final lines = <ReceiveLine>[];
    for (final l in _lines) {
      final q = double.tryParse(l.qty.text) ?? 0;
      if (q < 0 || q > l.item.remaining + 0.0005) {
        setState(
          () => _error =
              '${l.item.ingredientName}: quantity must be between 0 and ${fmtQty(l.item.remaining)}.',
        );
        return;
      }
      if (q == 0) continue;
      lines.add(
        ReceiveLine(
          purchaseItemId: l.item.id,
          quantity: q.toStringAsFixed(3),
          price: (double.tryParse(l.price.text) ?? 0).toStringAsFixed(2),
        ),
      );
    }
    if (lines.isEmpty) {
      setState(() => _error = 'Enter a quantity for at least one item.');
      return;
    }
    setState(() => _error = null);
    context.read<ReceiveCubit>().submit(
      ReceiveDraft(
        purchaseId: widget.po.id,
        date: _date,
        notes: _notes.text.trim(),
        lines: lines,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select((ReceiveCubit c) => c.state.busy);
    if (_lines.isEmpty) {
      return const EmptyState(
        title: 'Everything received',
        message: 'All items of this order have been delivered.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        SectionCard(
          title: widget.po.number,
          child: Column(
            children: [
              InfoRow('Supplier', widget.po.supplierName),
              InfoRow('Warehouse', widget.po.warehouseName),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        DateField(
          label: 'Received date',
          value: _date,
          onChanged: (v) => setState(() => _date = v ?? _date),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final l in _lines)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: NeuContainer(
              depth: NeuDepth.raisedSm,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.item.ingredientName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Left to receive: ${fmtQty(l.item.remaining, l.item.unit)}',
                    style: const TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: NeuTextField(
                          controller: l.qty,
                          hint: 'Received qty',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: NeuTextField(
                          controller: l.price,
                          hint: 'Price',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        NeuTextField(
          controller: _notes,
          label: 'Notes',
          prefixIcon: LucideIcons.stickyNote,
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(_error!, style: const TextStyle(color: AppColors.dangerDark)),
        ],
        const SizedBox(height: AppSpacing.xl),
        NeuButton(
          label: 'Confirm receipt',
          icon: LucideIcons.packageCheck,
          loading: busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
