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

class SupplierPaymentsPage extends StatelessWidget {
  const SupplierPaymentsPage({super.key, this.supplierId});
  final String? supplierId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PaymentListCubit(sl<PurchasingUseCases>(), supplierId: supplierId)
          ..load(),
    child: const _PaymentsView(),
  );
}

class _PaymentsView extends StatelessWidget {
  const _PaymentsView();

  @override
  Widget build(BuildContext context) {
    final access = PurchasingAccess.of(context);
    final cubit = context.read<PaymentListCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Supplier payments')),
      body: PagedBody<PaymentListCubit, SupplierPayment>(
        emptyTitle: 'No payments',
        emptyMessage: 'Payments made to suppliers appear here.',
        emptyIcon: LucideIcons.banknote,
        header: SizedBox(
          height: 52,
          child: StatefulBuilder(
            builder: (context, setState) => ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              children: [
                for (final f in const [
                  (null, 'All'),
                  ('COMPLETED', 'Completed'),
                  ('VOID', 'Void'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: cubit.status == f.$1,
                      onSelected: (_) {
                        cubit.setStatus(f.$1);
                        setState(() {});
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        itemBuilder: (context, p) => NeuContainer(
          depth: NeuDepth.raisedSm,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p.number,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  StatusPill(
                    p.isVoid ? 'Void' : 'Completed',
                    tone: p.isVoid ? PillTone.danger : PillTone.success,
                  ),
                ],
              ),
              Text(
                '${p.supplierName}${p.purchaseNumber == null ? ' · on account' : ' · ${p.purchaseNumber}'}',
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Text(
                    '${p.date} · ${p.method.label}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const Spacer(),
                  Text(
                    fmtMoney(context, p.amount),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: p.isVoid ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ],
              ),
              if (p.isVoid && p.voidReason.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Reason: ${p.voidReason}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.dangerDark,
                    ),
                  ),
                ),
              if (access.canWrite && !p.isVoid)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    icon: const Icon(
                      LucideIcons.ban,
                      size: 16,
                      color: AppColors.danger,
                    ),
                    label: const Text(
                      'Void',
                      style: TextStyle(color: AppColors.danger),
                    ),
                    onPressed: () async {
                      final reason = await promptDialog(
                        context,
                        title: 'Void payment',
                        label: 'Reason',
                      );
                      if (reason == null || !context.mounted) return;
                      final err = await context
                          .read<PaymentListCubit>()
                          .voidPayment(p.id, reason);
                      if (context.mounted) {
                        showAppSnack(
                          context,
                          err ?? 'Payment voided',
                          error: err != null,
                        );
                      }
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

// ================================================================== form

class PaymentFormPage extends StatelessWidget {
  const PaymentFormPage({
    super.key,
    this.purchaseOrderId,
    this.supplierId,
    this.due,
  });
  final String? purchaseOrderId;
  final String? supplierId;
  final String? due;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PaymentFormCubit(sl<PurchasingUseCases>()),
    child: OpListener<PaymentFormCubit, SupplierPayment>(
      child: _PaymentForm(
        purchaseOrderId: purchaseOrderId,
        supplierId: supplierId,
        due: due,
      ),
    ),
  );
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm({this.purchaseOrderId, this.supplierId, this.due});
  final String? purchaseOrderId;
  final String? supplierId;
  final String? due;

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  late final _amount = TextEditingController(text: widget.due ?? '');
  final _ref = TextEditingController();
  final _note = TextEditingController();
  PayMethod _method = PayMethod.cash;
  String _date = isoDate(DateTime.now());
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final a = double.tryParse(_amount.text) ?? 0;
    if (a <= 0) {
      setState(() => _error = 'Enter an amount greater than 0.');
      return;
    }
    final max = double.tryParse(widget.due ?? '');
    if (max != null && a > max + 0.005) {
      setState(
        () => _error =
            'Amount cannot exceed the due amount (${max.toStringAsFixed(2)}).',
      );
      return;
    }
    setState(() => _error = null);
    context.read<PaymentFormCubit>().submit(
      PaymentDraft(
        purchaseOrderId: widget.purchaseOrderId,
        supplierId: widget.supplierId,
        amount: a.toStringAsFixed(2),
        method: _method,
        date: _date,
        reference: _ref.text.trim(),
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select((PaymentFormCubit c) => c.state.busy);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.purchaseOrderId == null ? 'Pay on account' : 'Add payment',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          if (widget.due != null) ...[
            SectionCard(
              child: InfoRow('Due', fmtMoney(context, widget.due), bold: true),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          NeuTextField(
            controller: _amount,
            label: 'Amount',
            prefixIcon: LucideIcons.banknote,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuDropdown<PayMethod>(
            label: 'Method',
            value: _method,
            items: [
              for (final m in PayMethod.values)
                DropdownMenuItem(value: m, child: Text(m.label)),
            ],
            onChanged: (v) => setState(() => _method = v ?? _method),
          ),
          const SizedBox(height: AppSpacing.lg),
          DateField(
            label: 'Payment date',
            value: _date,
            onChanged: (v) => setState(() => _date = v ?? _date),
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _ref,
            label: 'Transaction reference',
            prefixIcon: LucideIcons.hash,
          ),
          const SizedBox(height: AppSpacing.lg),
          NeuTextField(
            controller: _note,
            label: 'Note',
            prefixIcon: LucideIcons.stickyNote,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: const TextStyle(color: AppColors.dangerDark)),
          ],
          const SizedBox(height: AppSpacing.xl),
          NeuButton(
            label: 'Record payment',
            icon: LucideIcons.check,
            loading: busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// Builds the payment form from route query parameters.
Widget paymentFormFromQuery(GoRouterState state) => PaymentFormPage(
  purchaseOrderId: state.uri.queryParameters['po_id'],
  supplierId: state.uri.queryParameters['supplier_id'],
  due: state.uri.queryParameters['due'],
);
