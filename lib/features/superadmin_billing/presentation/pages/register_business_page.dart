import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business.dart';
import '../bloc/register_business_cubit.dart';
import '../widgets/common.dart';

class RegisterBusinessPage extends StatelessWidget {
  const RegisterBusinessPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RegisterBusinessCubit>()..loadOptions(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _bizEmail = TextEditingController();
  final _website = TextEditingController();
  final _coupon = TextEditingController();
  String? _plan;
  String? _timeZone;
  String _currency = 'INR';
  final Map<String, String> _errors = {};

  @override
  void dispose() {
    for (final c in [
      _email,
      _name,
      _contact,
      _address,
      _phone,
      _bizEmail,
      _website,
      _coupon,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    _errors.clear();
    void req(String key, TextEditingController c, String label) {
      if (c.text.trim().isEmpty) _errors[key] = '$label is required.';
    }

    req('email', _email, 'Owner email');
    req('name', _name, 'Business name');
    req('contact', _contact, 'Contact person');
    req('address', _address, 'Address');
    req('phone', _phone, 'Phone');
    req('bizEmail', _bizEmail, 'Business email');
    final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (_email.text.trim().isNotEmpty &&
        !emailRe.hasMatch(_email.text.trim())) {
      _errors['email'] = 'Enter a valid email.';
    }
    if (_bizEmail.text.trim().isNotEmpty &&
        !emailRe.hasMatch(_bizEmail.text.trim())) {
      _errors['bizEmail'] = 'Enter a valid email.';
    }
    setState(() {});
    return _errors.isEmpty;
  }

  void _submit() {
    if (!_validate()) return;
    context.read<RegisterBusinessCubit>().submit(
      RegisterBusinessInput(
        email: _email.text.trim(),
        businessName: _name.text.trim(),
        contactPerson: _contact.text.trim(),
        address: _address.text.trim(),
        phone: _phone.text.trim(),
        businessEmail: _bizEmail.text.trim(),
        website: _website.text.trim(),
        timeZone: _timeZone,
        currency: _currency,
        planId: _plan,
        couponCode: _plan == null ? null : _coupon.text.trim(),
      ),
    );
  }

  Future<void> _pickTimeZone(List<String> zones) async {
    final picked = await _pickFromList(context, 'Time zone', zones, _timeZone);
    if (picked != null) setState(() => _timeZone = picked);
  }

  Future<void> _pickCurrency(List<({String code, String name})> cs) async {
    final picked = await _pickFromList(context, 'Currency', [
      for (final c in cs) '${c.code} · ${c.name}',
    ], null);
    if (picked != null) setState(() => _currency = picked.split(' · ').first);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterBusinessCubit, RegisterBusinessState>(
      listenWhen: (p, c) =>
          p.error != c.error || p.successMessage != c.successMessage,
      listener: (context, s) {
        if (s.error != null) showAppSnack(context, s.error!, error: true);
        if (s.successMessage != null) {
          showAppSnack(context, s.successMessage!);
          context.pop(true);
        }
      },
      builder: (context, s) => Scaffold(
        appBar: AppBar(title: const Text('Register business')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const Text(
              'The owner receives login details by email automatically.',
              style: TextStyle(color: AppColors.inkSoft),
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _email,
              label: 'Owner login email',
              prefixIcon: LucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              errorText: _errors['email'],
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _name,
              label: 'Business name',
              prefixIcon: LucideIcons.store,
              errorText: _errors['name'],
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _contact,
              label: 'Contact person',
              prefixIcon: LucideIcons.userRound,
              errorText: _errors['contact'],
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _address,
              label: 'Address',
              prefixIcon: LucideIcons.mapPin,
              errorText: _errors['address'],
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _phone,
              label: 'Phone',
              prefixIcon: LucideIcons.phone,
              keyboardType: TextInputType.phone,
              errorText: _errors['phone'],
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _bizEmail,
              label: 'Business email',
              prefixIcon: LucideIcons.atSign,
              keyboardType: TextInputType.emailAddress,
              errorText: _errors['bizEmail'],
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _website,
              label: 'Website (optional)',
              prefixIcon: LucideIcons.globe,
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _PickerTile(
                    label: 'Time zone',
                    value: _timeZone ?? 'Default',
                    icon: LucideIcons.clock,
                    onTap: s.timeZones.isEmpty
                        ? null
                        : () => _pickTimeZone(s.timeZones),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _PickerTile(
                    label: 'Currency',
                    value: _currency,
                    icon: LucideIcons.coins,
                    onTap: s.currencies.isEmpty
                        ? null
                        : () => _pickCurrency(s.currencies),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Starting plan (optional)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'A plan starts immediately and an unpaid invoice is emailed to the owner.',
              style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
            ),
            const SizedBox(height: AppSpacing.md),
            if (s.loadingOptions)
              const SkeletonBox(height: 44)
            else
              ChoiceWrap<String?>(
                options: [
                  ('No plan', null),
                  for (final p in s.plans.where((p) => !p.isTrialPlan))
                    ('${p.label} · ${p.symbol}${p.price}', p.id),
                ],
                selected: _plan,
                onSelected: (v) => setState(() => _plan = v),
              ),
            if (_plan != null) ...[
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _coupon,
                label: 'Coupon code (optional)',
                prefixIcon: LucideIcons.ticket,
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
            NeuButton(
              label: 'Register business',
              icon: LucideIcons.badgePlus,
              loading: s.submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontSize: 14),
        ),
      ),
      GestureDetector(
        onTap: onTap,
        child: NeuContainer(
          depth: NeuDepth.inset,
          radius: AppRadius.md,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(
                LucideIcons.chevronDown,
                size: 16,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Searchable single-select list in a full-height sheet.
Future<String?> _pickFromList(
  BuildContext context,
  String title,
  List<String> items,
  String? current,
) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (c) => _SearchSheet(title: title, items: items, current: current),
);

class _SearchSheet extends StatefulWidget {
  const _SearchSheet({required this.title, required this.items, this.current});
  final String title;
  final List<String> items;
  final String? current;

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items
        .where((e) => e.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: NeuTextField(
                hint: 'Search ${widget.title.toLowerCase()}',
                prefixIcon: LucideIcons.search,
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (c, i) => ListTile(
                  title: Text(filtered[i]),
                  trailing: filtered[i] == widget.current
                      ? const Icon(LucideIcons.check, color: AppColors.brand)
                      : null,
                  onTap: () => Navigator.pop(c, filtered[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
