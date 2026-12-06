import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/platform_admin.dart';
import '../bloc/settings_cubit.dart';
import '../widgets/form_kit.dart';

class PlatformSettingsPage extends StatelessWidget {
  const PlatformSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<SettingsCubit>()..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (p, c) => p.feedback != c.feedback && c.feedback != null,
      listener: (context, s) => showAppSnack(
        context,
        s.feedback!.message,
        error: s.feedback!.isError,
      ),
      builder: (context, s) {
        final settings = s.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Platform settings')),
          body: settings != null
              ? _Form(
                  key: ValueKey(settings.updatedAt),
                  settings: settings,
                  saving: s.saving,
                )
              : s.loading
              ? const SkeletonList()
              : ErrorState(
                  message: s.error ?? 'Could not load settings.',
                  onRetry: context.read<SettingsCubit>().load,
                ),
        );
      },
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({super.key, required this.settings, required this.saving});
  final PlatformSettings settings;
  final bool saving;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  PlatformSettings get s => widget.settings;

  late final _trialDefault = TextEditingController(
    text: s.trialDefaultDays?.toString(),
  );
  late final _trialMax = TextEditingController(
    text: s.trialMaxDays?.toString(),
  );
  late final _grace = TextEditingController(text: s.graceDays?.toString());
  late final _reminder = TextEditingController(text: s.reminderDays);
  late final _dueDays = TextEditingController(
    text: s.invoiceDueDays?.toString(),
  );
  late final _invReminder = TextEditingController(text: s.invoiceReminderDays);
  late final _company = TextEditingController(text: s.companyName);
  late final _address = TextEditingController(text: s.companyAddress);
  late final _email = TextEditingController(text: s.companyEmail);
  late final _phone = TextEditingController(text: s.companyPhone);
  late final _taxId = TextEditingController(text: s.taxId);
  late final _payment = TextEditingController(text: s.paymentInstructions);
  String? _error;

  List<TextEditingController> get _all => [
    _trialDefault,
    _trialMax,
    _grace,
    _reminder,
    _dueDays,
    _invReminder,
    _company,
    _address,
    _email,
    _phone,
    _taxId,
    _payment,
  ];

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  /// Whole-number fields: empty = back to server default (null).
  (Object?, String?) _num(TextEditingController c, String label) {
    final t = c.text.trim();
    if (t.isEmpty) return (null, null);
    final v = int.tryParse(t);
    if (v == null || v < 0) return (null, '$label must be a whole number.');
    return (v, null);
  }

  String? _days(String label, String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    final ok = t.split(',').every((p) => int.tryParse(p.trim()) != null);
    return ok
        ? null
        : '$label must be comma-separated whole numbers, e.g. 7,3,1.';
  }

  void _save() {
    final changes = <String, Object?>{};
    String? err;

    void numField(
      String key,
      TextEditingController c,
      String label,
      int? original,
    ) {
      final (v, e) = _num(c, label);
      err ??= e;
      if (e == null && v != original) changes[key] = v;
    }

    void textField(String key, TextEditingController c, String original) {
      if (c.text.trim() != original) changes[key] = c.text.trim();
    }

    numField(
      'trial_default_days',
      _trialDefault,
      'Default trial days',
      s.trialDefaultDays,
    );
    numField('trial_max_days', _trialMax, 'Longest trial', s.trialMaxDays);
    numField('grace_days', _grace, 'Grace days', s.graceDays);
    numField(
      'invoice_due_days',
      _dueDays,
      'Invoice due days',
      s.invoiceDueDays,
    );
    err ??=
        _days('Subscription reminders', _reminder.text) ??
        _days('Invoice reminders', _invReminder.text);
    textField('reminder_days', _reminder, s.reminderDays);
    textField('invoice_reminder_days', _invReminder, s.invoiceReminderDays);
    textField('company_name', _company, s.companyName);
    textField('company_address', _address, s.companyAddress);
    textField('company_email', _email, s.companyEmail);
    textField('company_phone', _phone, s.companyPhone);
    textField('tax_id', _taxId, s.taxId);
    textField('payment_instructions', _payment, s.paymentInstructions);

    final td = changes.containsKey('trial_default_days')
        ? changes['trial_default_days']
        : s.trialDefaultDays;
    final tm = changes.containsKey('trial_max_days')
        ? changes['trial_max_days']
        : s.trialMaxDays;
    if (err == null && td is int && tm is int && td > tm) {
      err = 'Default trial days cannot be more than the longest trial.';
    }

    setState(() => _error = err);
    if (err == null) context.read<SettingsCubit>().save(changes);
  }

  String _list(List<int> v) => v.join(', ');

  @override
  Widget build(BuildContext context) {
    final e = s.effective;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        if (_error != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: AppRadius.mdAll,
            ),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.dangerDark),
            ),
          ),
          gap,
        ],
        _section(
          'Subscriptions',
          'Leave a number empty to use the server default (shown in the hint).',
        ),
        NeuTextField(
          controller: _trialDefault,
          label: 'Default trial days',
          hint: 'Default: ${e.trialDefaultDays}',
          keyboardType: TextInputType.number,
        ),
        gap,
        NeuTextField(
          controller: _trialMax,
          label: 'Longest trial (days)',
          hint: 'Default: ${e.trialMaxDays}',
          keyboardType: TextInputType.number,
        ),
        gap,
        NeuTextField(
          controller: _grace,
          label: 'Grace days after a plan ends',
          hint: 'Default: ${e.graceDays}',
          keyboardType: TextInputType.number,
        ),
        gap,
        NeuTextField(
          controller: _reminder,
          label: 'Subscription reminder days',
          hint: 'Default: ${_list(e.reminderDays)}',
        ),
        const SizedBox(height: AppSpacing.xxl),
        _section(
          'Invoices',
          'Comma-separated; negative numbers are days after the due date.',
        ),
        NeuTextField(
          controller: _dueDays,
          label: 'Invoice due days',
          hint: 'Default: ${e.invoiceDueDays}',
          keyboardType: TextInputType.number,
        ),
        gap,
        NeuTextField(
          controller: _invReminder,
          label: 'Payment reminder days',
          hint: 'Default: ${_list(e.invoiceReminderDays)}',
        ),
        const SizedBox(height: AppSpacing.xxl),
        _section('Company (shown on invoices)', null),
        NeuTextField(controller: _company, label: 'Company name'),
        gap,
        NeuTextField(controller: _address, label: 'Address'),
        gap,
        NeuTextField(
          controller: _email,
          label: 'Email',
          keyboardType: TextInputType.emailAddress,
        ),
        gap,
        NeuTextField(
          controller: _phone,
          label: 'Phone',
          keyboardType: TextInputType.phone,
        ),
        gap,
        NeuTextField(controller: _taxId, label: 'Tax ID (GSTIN)'),
        gap,
        NeuTextField(
          controller: _payment,
          label: 'Payment instructions',
          hint: 'UPI ID, bank account…',
        ),
        if (s.updatedAt != null) ...[
          gap,
          Text(
            'Last updated ${formatDateTime(s.updatedAt)}${s.updatedByEmail == null ? '' : ' by ${s.updatedByEmail}'}',
            style: const TextStyle(fontSize: 12.5),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        NeuButton(
          label: 'Save changes',
          loading: widget.saving,
          onPressed: _save,
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _section(String title, String? hint) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        if (hint != null) Text(hint, style: const TextStyle(fontSize: 12.5)),
      ],
    ),
  );
}
