import 'package:flutter/material.dart';

import '../../../../core/network/paginated.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/invoice.dart';
import '../format.dart';
import 'common.dart';

Future<PaymentInput?> showRecordPaymentSheet(
  BuildContext context,
  Invoice invoice,
) => showFormSheet<PaymentInput>(
  context,
  title: 'Record payment',
  builder: (c) => _PaymentForm(invoice: invoice),
);

class _PaymentForm extends StatefulWidget {
  const _PaymentForm({required this.invoice});
  final Invoice invoice;

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  String _method = 'UPI';
  late final _amount = TextEditingController(text: widget.invoice.balance);
  final _ref = TextEditingController();
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final amt = toNum(_amount.text.trim());
    if (amt <= 0) {
      setState(() => _error = 'Enter an amount greater than zero.');
      return;
    }
    if (amt > toNum(widget.invoice.balance) + 0.0001) {
      setState(
        () => _error =
            'Cannot be more than the balance due (${formatMoney(widget.invoice.balance, widget.invoice.symbol)}).',
      );
      return;
    }
    Navigator.pop(
      context,
      PaymentInput(
        method: _method,
        amount: _amount.text.trim(),
        reference: _ref.text.trim(),
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${inv.number} · balance due ${formatMoney(inv.balance, inv.symbol)}',
          style: const TextStyle(color: AppColors.inkSoft),
        ),
        if (inv.isPlanRequest)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Paying this plan request in full starts the subscription automatically.',
              style: TextStyle(color: AppColors.warningDark, fontSize: 13),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        ChoiceWrap<String>(
          options: paymentMethods,
          selected: _method,
          onSelected: (v) => setState(() => _method = v),
        ),
        const SizedBox(height: AppSpacing.lg),
        NeuTextField(
          controller: _amount,
          label: 'Amount (${inv.symbol})',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _error,
        ),
        const SizedBox(height: AppSpacing.md),
        NeuTextField(
          controller: _ref,
          label: 'Reference (UTR, UPI ref, cheque no.)',
        ),
        const SizedBox(height: AppSpacing.md),
        NeuTextField(controller: _note, label: 'Note (optional)'),
        const SizedBox(height: AppSpacing.xl),
        NeuButton(label: 'Record payment', onPressed: _submit),
      ],
    );
  }
}

class RefundResult {
  const RefundResult({
    required this.method,
    this.amount,
    this.reference,
    this.note,
    required this.endSubscription,
  });
  final String method;
  final String? amount, reference, note;
  final bool endSubscription;
}

Future<RefundResult?> showRefundSheet(BuildContext context, Invoice invoice) =>
    showFormSheet<RefundResult>(
      context,
      title: 'Record refund',
      builder: (c) => _RefundForm(invoice: invoice),
    );

class _RefundForm extends StatefulWidget {
  const _RefundForm({required this.invoice});
  final Invoice invoice;

  @override
  State<_RefundForm> createState() => _RefundFormState();
}

class _RefundFormState extends State<_RefundForm> {
  String _method = 'BANK_TRANSFER';
  late final _amount = TextEditingController(text: widget.invoice.netPaid);
  final _ref = TextEditingController();
  final _note = TextEditingController();
  bool _end = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final amt = toNum(_amount.text.trim());
    if (amt <= 0) {
      setState(() => _error = 'Enter an amount greater than zero.');
      return;
    }
    if (amt > toNum(widget.invoice.netPaid) + 0.0001) {
      setState(
        () => _error =
            'Cannot be more than what is paid (${formatMoney(widget.invoice.netPaid, widget.invoice.symbol)}).',
      );
      return;
    }
    Navigator.pop(
      context,
      RefundResult(
        method: _method,
        amount: _amount.text.trim(),
        reference: _ref.text.trim(),
        note: _note.text.trim(),
        endSubscription: _end,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${inv.number} · refundable ${formatMoney(inv.netPaid, inv.symbol)}',
          style: const TextStyle(color: AppColors.inkSoft),
        ),
        const SizedBox(height: AppSpacing.lg),
        ChoiceWrap<String>(
          options: paymentMethods,
          selected: _method,
          onSelected: (v) => setState(() => _method = v),
        ),
        const SizedBox(height: AppSpacing.lg),
        NeuTextField(
          controller: _amount,
          label: 'Amount (${inv.symbol})',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _error,
        ),
        const SizedBox(height: AppSpacing.md),
        NeuTextField(controller: _ref, label: 'Reference'),
        const SizedBox(height: AppSpacing.md),
        NeuTextField(controller: _note, label: 'Note (optional)'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('End the subscription'),
          subtitle: const Text('Also stops the paid plan now'),
          value: _end,
          onChanged: (v) => setState(() => _end = v),
        ),
        const SizedBox(height: AppSpacing.lg),
        NeuButton(label: 'Record refund', onPressed: _submit),
      ],
    );
  }
}
