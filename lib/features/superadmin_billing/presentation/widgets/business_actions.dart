import 'package:flutter/material.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business.dart';
import 'common.dart';

/// Result of the change-subscription sheet.
class ChangePlanResult {
  const ChangePlanResult(this.planId, this.coupon, this.payment);
  final String planId;
  final String? coupon;
  final PaymentInput? payment;
}

List<(String, String)> _planOptions(
  List<Plan> plans, {
  bool includeTrial = false,
}) => [
  for (final p in plans)
    if (includeTrial || !p.isTrialPlan)
      ('${p.label} · ${formatPlanPrice(p)}', p.id),
];

String formatPlanPrice(Plan p) => '${p.symbol}${p.price}';

Future<ChangePlanResult?> showChangePlanSheet(
  BuildContext context,
  List<Plan> plans, {
  String? currentPlanId,
}) => showFormSheet<ChangePlanResult>(
  context,
  title: 'Change subscription',
  builder: (c) => _ChangePlanForm(plans: plans, currentPlanId: currentPlanId),
);

class _ChangePlanForm extends StatefulWidget {
  const _ChangePlanForm({required this.plans, this.currentPlanId});
  final List<Plan> plans;
  final String? currentPlanId;

  @override
  State<_ChangePlanForm> createState() => _ChangePlanFormState();
}

class _ChangePlanFormState extends State<_ChangePlanForm> {
  String? _plan;
  bool _paid = false;
  String _method = 'UPI';
  final _coupon = TextEditingController();
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _coupon.dispose();
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _submit() {
    if (_plan == null) {
      setState(() => _error = 'Choose a plan.');
      return;
    }
    Navigator.pop(
      context,
      ChangePlanResult(
        _plan!,
        _coupon.text.trim().isEmpty ? null : _coupon.text.trim(),
        _paid
            ? PaymentInput(
                method: _method,
                amount: _amount.text.trim(),
                reference: _reference.text.trim(),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = _planOptions(widget.plans);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Renewing the same plan adds the new period after the current end date. '
          'Another plan starts now. Free trials use "Grant trial".',
          style: TextStyle(color: AppColors.inkSoft),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (options.isEmpty)
          const Text('No paid plans available.')
        else
          ChoiceWrap<String>(
            options: options,
            selected: _plan,
            onSelected: (v) => setState(() => _plan = v),
          ),
        const SizedBox(height: AppSpacing.lg),
        NeuTextField(
          controller: _coupon,
          label: 'Coupon code (optional)',
          hint: 'e.g. DIWALI20',
        ),
        const SizedBox(height: AppSpacing.md),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Payment already received'),
          subtitle: const Text('Records the payment on the invoice now'),
          value: _paid,
          onChanged: (v) => setState(() => _paid = v),
        ),
        if (_paid) ...[
          ChoiceWrap<String>(
            options: paymentMethods,
            selected: _method,
            onSelected: (v) => setState(() => _method = v),
          ),
          const SizedBox(height: AppSpacing.md),
          NeuTextField(
            controller: _amount,
            label: 'Amount (blank = invoice total)',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: AppSpacing.md),
          NeuTextField(
            controller: _reference,
            label: 'Reference (UTR / UPI ref)',
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.dangerDark),
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
        NeuButton(label: 'Apply change', onPressed: _submit),
      ],
    );
  }
}

/// (planId, days)
Future<(String, int)?> showTrialSheet(BuildContext context, List<Plan> plans) =>
    showFormSheet<(String, int)>(
      context,
      title: 'Grant free trial',
      builder: (c) => _TrialForm(plans: plans),
    );

class _TrialForm extends StatefulWidget {
  const _TrialForm({required this.plans});
  final List<Plan> plans;

  @override
  State<_TrialForm> createState() => _TrialFormState();
}

class _TrialFormState extends State<_TrialForm> {
  String? _plan;
  final _days = TextEditingController(text: '14');
  String? _error;

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  void _submit() {
    final d = int.tryParse(_days.text.trim());
    if (_plan == null) {
      setState(() => _error = 'Choose a plan.');
    } else if (d == null || d < 1 || d > 365) {
      setState(
        () => _error =
            'Enter days between 1 and 365 (the server enforces its own maximum).',
      );
    } else {
      Navigator.pop(context, (_plan!, d));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Gives the plan for free. Not allowed while the business has an active paid subscription.',
        style: TextStyle(color: AppColors.inkSoft),
      ),
      const SizedBox(height: AppSpacing.lg),
      ChoiceWrap<String>(
        options: _planOptions(widget.plans, includeTrial: true),
        selected: _plan,
        onSelected: (v) => setState(() => _plan = v),
      ),
      const SizedBox(height: AppSpacing.lg),
      NeuTextField(
        controller: _days,
        label: 'Days',
        keyboardType: TextInputType.number,
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _error!,
            style: const TextStyle(color: AppColors.dangerDark),
          ),
        ),
      const SizedBox(height: AppSpacing.xl),
      NeuButton(label: 'Grant trial', onPressed: _submit),
    ],
  );
}

/// (days, reason)
Future<(int, String?)?> showExtendSheet(BuildContext context) =>
    showFormSheet<(int, String?)>(
      context,
      title: 'Extend subscription',
      builder: (c) => const _ExtendForm(),
    );

class _ExtendForm extends StatefulWidget {
  const _ExtendForm();

  @override
  State<_ExtendForm> createState() => _ExtendFormState();
}

class _ExtendFormState extends State<_ExtendForm> {
  final _days = TextEditingController(text: '7');
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _days.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Adds free days (no invoice). The owner is emailed with your reason.',
        style: TextStyle(color: AppColors.inkSoft),
      ),
      const SizedBox(height: AppSpacing.lg),
      NeuTextField(
        controller: _days,
        label: 'Days (1–365)',
        keyboardType: TextInputType.number,
        errorText: _error,
      ),
      const SizedBox(height: AppSpacing.md),
      NeuTextField(
        controller: _reason,
        label: 'Reason (optional)',
        hint: 'e.g. Outage on 10 Nov',
      ),
      const SizedBox(height: AppSpacing.xl),
      NeuButton(
        label: 'Extend',
        onPressed: () {
          final d = int.tryParse(_days.text.trim());
          if (d == null || d < 1 || d > 365) {
            setState(() => _error = 'Enter 1 to 365 days.');
            return;
          }
          Navigator.pop(context, (
            d,
            _reason.text.trim().isEmpty ? null : _reason.text.trim(),
          ));
        },
      ),
    ],
  );
}

/// Generic "reason required" sheet (suspend business, void invoice).
Future<String?> showReasonSheet(
  BuildContext context, {
  required String title,
  required String description,
  required String action,
  String hint = 'Reason',
}) => showFormSheet<String>(
  context,
  title: title,
  builder: (c) =>
      _ReasonForm(description: description, action: action, hint: hint),
);

class _ReasonForm extends StatefulWidget {
  const _ReasonForm({
    required this.description,
    required this.action,
    required this.hint,
  });
  final String description, action, hint;

  @override
  State<_ReasonForm> createState() => _ReasonFormState();
}

class _ReasonFormState extends State<_ReasonForm> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.description,
        style: const TextStyle(color: AppColors.inkSoft),
      ),
      const SizedBox(height: AppSpacing.lg),
      NeuTextField(controller: _c, label: widget.hint, errorText: _error),
      const SizedBox(height: AppSpacing.xl),
      NeuButton(
        label: widget.action,
        onPressed: () {
          if (_c.text.trim().isEmpty) {
            setState(() => _error = 'A reason is required.');
            return;
          }
          Navigator.pop(context, _c.text.trim());
        },
      ),
    ],
  );
}
