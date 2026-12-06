import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/plan.dart';
import '../bloc/list_cubits.dart';
import '../widgets/form_kit.dart';
import '../widgets/paged_scaffold.dart';

class PlansPage extends StatefulWidget {
  const PlansPage({super.key});

  @override
  State<PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<PlansPage> {
  late final PlansCubit _cubit = sl<PlansCubit>();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _form([Plan? plan]) => showFormSheet<void>(
    context,
    (_) => PlanFormSheet(cubit: _cubit, plan: plan),
  );

  Future<void> _onMenu(String action, Plan p) async {
    if (action == 'edit') {
      await _form(p);
      return;
    }
    final confirmed = await confirmDelete(context, 'plan "${p.name}"');
    if (confirmed) await _cubit.delete(p.id);
  }

  Future<void> _open(Plan p) async {
    await context.push('/admin/plans/${p.id}', extra: p);
    if (mounted) await _cubit.load(refresh: true);
  }

  @override
  Widget build(BuildContext context) => PagedScaffold<Plan>(
    title: 'Plans',
    cubit: _cubit,
    emptyTitle: 'No plans yet',
    emptyMessage: 'Create the first subscription plan.',
    emptyIcon: LucideIcons.layers,
    addLabel: 'New plan',
    onAdd: _form,
    itemBuilder: (context, p) => AdminCard(
      onTap: () => _open(p),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        p.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusPill(
                      p.billingCycle == 'yearly' ? 'Yearly' : 'Monthly',
                      tone: PillTone.info,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  p.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '₹ ${p.price}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandStrong,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (v) => _onMenu(v, p),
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

class PlanFormSheet extends StatefulWidget {
  const PlanFormSheet({super.key, required this.cubit, this.plan});
  final PlansCubit cubit;
  final Plan? plan;

  @override
  State<PlanFormSheet> createState() => _PlanFormSheetState();
}

class _PlanFormSheetState extends State<PlanFormSheet> {
  late final _desc = TextEditingController(text: widget.plan?.description);
  late final _price = TextEditingController(text: widget.plan?.price);
  late final _order = TextEditingController(
    text: widget.plan?.planOrderId.toString(),
  );
  late String _cycle = widget.plan?.billingCycle ?? 'monthly';
  late String? _name = widget.plan?.name;
  List<String> _names = const ['Trail', 'Starter', 'Business', 'Enterprise'];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.cubit.planTypes().then((r) {
      r.fold((_) {}, (types) {
        if (mounted && types.isNotEmpty) {
          setState(() => _names = types.map((t) => t.code).toList());
        }
      });
    });
  }

  @override
  void dispose() {
    _desc.dispose();
    _price.dispose();
    _order.dispose();
    super.dispose();
  }

  /// Returns an error message, or null when the form is valid.
  String? _validate() {
    if (_name == null) return 'Choose a plan name.';
    if (_desc.text.trim().isEmpty) return 'Enter a description.';
    if (!isMoney(_price.text)) return 'Enter a valid price, e.g. 79.99.';
    if (int.tryParse(_order.text.trim()) == null) {
      return 'Enter the display order as a number.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final draft = PlanDraft(
      name: _name!,
      billingCycle: _cycle,
      description: _desc.text.trim(),
      price: _price.text.trim(),
      planOrderId: int.parse(_order.text.trim()),
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    final plan = widget.plan;
    final ok = plan == null
        ? await widget.cubit.create(draft)
        : await widget.cubit.update(plan.id, draft);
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
    title: widget.plan == null ? 'New plan' : 'Edit plan',
    busy: _busy,
    error: _error,
    onSubmit: _submit,
    children: [
      ChoiceRow<String>(
        label: 'Name',
        options: {for (final n in _names) n: n},
        value: _name,
        onChanged: (v) => setState(() => _name = v),
      ),
      gap,
      ChoiceRow<String>(
        label: 'Billing cycle',
        options: const {
          'monthly': 'Monthly (30 days)',
          'yearly': 'Yearly (365 days)',
        },
        value: _cycle,
        onChanged: (v) => setState(() => _cycle = v),
      ),
      gap,
      NeuTextField(
        controller: _desc,
        label: 'Description',
        hint: 'Business monthly plan',
      ),
      gap,
      NeuTextField(
        controller: _price,
        label: 'Price (INR)',
        hint: '79.99',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      gap,
      NeuTextField(
        controller: _order,
        label: 'Display order',
        hint: '1',
        keyboardType: TextInputType.number,
      ),
    ],
  );
}
