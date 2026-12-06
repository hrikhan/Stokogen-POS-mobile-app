import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/coupon.dart';
import '../../domain/entities/plan.dart';
import '../bloc/list_cubits.dart';
import '../widgets/form_kit.dart';
import '../widgets/paged_scaffold.dart';

class CouponsPage extends StatefulWidget {
  const CouponsPage({super.key});

  @override
  State<CouponsPage> createState() => _CouponsPageState();
}

class _CouponsPageState extends State<CouponsPage> {
  late final CouponsCubit _cubit = sl<CouponsCubit>();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _form([Coupon? c]) => showFormSheet<void>(
    context,
    (_) => CouponFormSheet(cubit: _cubit, coupon: c),
  );

  Future<void> _validate() =>
      showFormSheet<void>(context, (_) => ValidateCouponSheet(cubit: _cubit));

  Future<void> _onMenu(String action, Coupon c) async {
    if (action == 'edit') {
      await _form(c);
      return;
    }
    final confirmed = await confirmDelete(context, 'coupon ${c.code}');
    if (confirmed) await _cubit.delete(c.id);
  }

  String _value(Coupon c) =>
      c.isPercentage ? '${c.discountValue}% off' : '₹ ${c.discountValue} off';

  @override
  Widget build(BuildContext context) => PagedScaffold<Coupon>(
    title: 'Coupons',
    cubit: _cubit,
    emptyTitle: 'No coupons yet',
    emptyMessage: 'Create a discount coupon for subscriptions.',
    emptyIcon: LucideIcons.ticketPercent,
    addLabel: 'New coupon',
    onAdd: _form,
    actions: [
      IconButton(
        tooltip: 'Check a coupon',
        icon: const Icon(LucideIcons.badgeCheck),
        onPressed: _validate,
      ),
    ],
    itemBuilder: (context, c) => AdminCard(
      onTap: () => _form(c),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      c.code,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusPill(
                      c.isActive ? 'Active' : 'Inactive',
                      tone: c.isActive ? PillTone.success : PillTone.neutral,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _value(c),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandStrong,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    c.appliesToAllPlans
                        ? 'All plans'
                        : c.plans.map((p) => p.name).join(', '),
                    'Used ${c.usedCount}${c.usageLimit == null ? '' : ' / ${c.usageLimit}'}',
                    if (c.validUntil != null)
                      'Until ${formatDateTime(c.validUntil)}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (v) => _onMenu(v, c),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    ),
  );
}

class CouponFormSheet extends StatefulWidget {
  const CouponFormSheet({super.key, required this.cubit, this.coupon});
  final CouponsCubit cubit;
  final Coupon? coupon;

  @override
  State<CouponFormSheet> createState() => _CouponFormSheetState();
}

class _CouponFormSheetState extends State<CouponFormSheet> {
  late final _code = TextEditingController(text: widget.coupon?.code);
  late final _desc = TextEditingController(text: widget.coupon?.description);
  late final _value = TextEditingController(text: widget.coupon?.discountValue);
  late final _limit = TextEditingController(
    text: widget.coupon?.usageLimit?.toString(),
  );
  late String _type = widget.coupon?.discountType ?? 'percentage';
  late bool _active = widget.coupon?.isActive ?? true;
  late DateTime? _from = widget.coupon?.validFrom?.toLocal();
  late DateTime? _until = widget.coupon?.validUntil?.toLocal();
  late final Set<String> _planIds = {...?widget.coupon?.plans.map((p) => p.id)};
  List<Plan> _plans = const [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.cubit.plans().then((r) {
      r.fold((_) {}, (list) {
        if (mounted) setState(() => _plans = list);
      });
    });
  }

  @override
  void dispose() {
    _code.dispose();
    _desc.dispose();
    _value.dispose();
    _limit.dispose();
    super.dispose();
  }

  String? _validate() {
    if (_code.text.trim().isEmpty) return 'Enter a coupon code.';
    final v = double.tryParse(_value.text.trim());
    if (!isMoney(_value.text) || v == null || v <= 0) {
      return 'Enter a discount value greater than 0.';
    }
    if (_type == 'percentage' && v > 100) {
      return 'A percentage discount cannot be more than 100.';
    }
    if (_limit.text.trim().isNotEmpty &&
        int.tryParse(_limit.text.trim()) == null) {
      return 'Usage limit must be a whole number, or empty for unlimited.';
    }
    if (_from != null && _until != null && _from!.isAfter(_until!)) {
      return '"Valid from" cannot be after "Valid until".';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final draft = CouponDraft(
      code: _code.text.trim().toUpperCase(),
      description: _desc.text.trim(),
      discountType: _type,
      discountValue: _value.text.trim(),
      planIds: _planIds.toList(),
      isActive: _active,
      validFrom: _from,
      validUntil: _until,
      usageLimit: parseOptionalInt(_limit.text),
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    final c = widget.coupon;
    final ok = c == null
        ? await widget.cubit.create(draft)
        : await widget.cubit.update(c.id, draft);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = widget.cubit.state.feedback?.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: widget.coupon == null ? 'New coupon' : 'Edit coupon',
    busy: _busy,
    error: _error,
    onSubmit: _submit,
    children: [
      NeuTextField(controller: _code, label: 'Code', hint: 'SAVE10'),
      gap,
      NeuTextField(
        controller: _desc,
        label: 'Description (optional)',
        hint: 'Ten percent off',
      ),
      gap,
      ChoiceRow<String>(
        label: 'Discount type',
        options: const {'percentage': 'Percentage', 'fixed': 'Fixed amount'},
        value: _type,
        onChanged: (v) => setState(() => _type = v),
      ),
      gap,
      NeuTextField(
        controller: _value,
        label: _type == 'percentage' ? 'Discount (%)' : 'Discount (INR)',
        hint: '10',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      gap,
      Text(
        'Applies to',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        _planIds.isEmpty ? 'All plans' : 'Selected plans only',
        style: const TextStyle(fontSize: 12.5),
      ),
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final p in _plans)
            FilterChip(
              label: Text('${p.name} · ${p.billingCycle}'),
              selected: _planIds.contains(p.id),
              onSelected: (s) => setState(
                () => s ? _planIds.add(p.id) : _planIds.remove(p.id),
              ),
            ),
        ],
      ),
      gap,
      DateTimeField(
        label: 'Valid from',
        value: _from,
        onChanged: (v) => setState(() => _from = v),
      ),
      gap,
      DateTimeField(
        label: 'Valid until',
        value: _until,
        onChanged: (v) => setState(() => _until = v),
      ),
      gap,
      NeuTextField(
        controller: _limit,
        label: 'Usage limit',
        hint: 'Empty = unlimited',
        keyboardType: TextInputType.number,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Active'),
        value: _active,
        onChanged: (v) => setState(() => _active = v),
      ),
    ],
  );
}

class ValidateCouponSheet extends StatefulWidget {
  const ValidateCouponSheet({super.key, required this.cubit});
  final CouponsCubit cubit;

  @override
  State<ValidateCouponSheet> createState() => _ValidateCouponSheetState();
}

class _ValidateCouponSheetState extends State<ValidateCouponSheet> {
  final _code = TextEditingController();
  List<Plan> _plans = const [];
  String? _planId;
  String? _error;
  CouponValidation? _result;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.cubit.plans().then((r) {
      r.fold((_) {}, (list) {
        if (mounted) setState(() => _plans = list);
      });
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_code.text.trim().isEmpty || _planId == null) {
      setState(() => _error = 'Enter a code and choose a plan.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    final r = await widget.cubit.validate(_code.text.trim(), _planId!);
    if (!mounted) return;
    setState(() {
      _busy = false;
      r.fold((f) => _error = f.message, (v) => _result = v);
    });
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Check a coupon',
    submitLabel: 'Check',
    busy: _busy,
    error: _error,
    onSubmit: _check,
    children: [
      NeuTextField(controller: _code, label: 'Code', hint: 'SAVE10'),
      gap,
      ChoiceRow<String>(
        label: 'Plan',
        options: {
          for (final p in _plans) p.id: '${p.name} · ${p.billingCycle}',
        },
        value: _planId,
        onChanged: (v) => setState(() => _planId = v),
      ),
      if (_result != null) ...[
        gap,
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.successSoft,
            borderRadius: AppRadius.mdAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_result!.couponCode} is valid for ${_result!.planName}',
                style: const TextStyle(
                  color: AppColors.successDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Discount ₹ ${_result!.discountAmount}  ·  Final price ₹ ${_result!.finalPrice}',
                style: const TextStyle(color: AppColors.successDark),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
