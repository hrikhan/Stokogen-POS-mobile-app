import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/plan.dart';
import '../bloc/plan_detail_cubit.dart';
import '../widgets/form_kit.dart';
import '../widgets/paged_scaffold.dart';

class PlanDetailPage extends StatelessWidget {
  const PlanDetailPage({super.key, required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PlanDetailCubit>(param1: plan)..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  Future<void> _limitForm(BuildContext context, {PlanLimit? limit}) {
    final cubit = context.read<PlanDetailCubit>();
    return showFormSheet<void>(
      context,
      (_) => _LimitSheet(cubit: cubit, limit: limit),
    );
  }

  Future<void> _removeLimit(BuildContext context, PlanLimit l) async {
    final cubit = context.read<PlanDetailCubit>();
    final confirmed = await confirmDelete(context, 'limit "${l.label}"');
    if (confirmed) await cubit.removeLimit(l);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlanDetailCubit, PlanDetailState>(
      listenWhen: (p, c) => p.feedback != c.feedback && c.feedback != null,
      listener: (context, s) => showAppSnack(
        context,
        s.feedback!.message,
        error: s.feedback!.isError,
      ),
      builder: (context, s) {
        final plan = s.plan;
        return Scaffold(
          appBar: AppBar(title: Text(plan.name)),
          floatingActionButton: s.availableTypes.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _limitForm(context),
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.white,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('Add limit'),
                ),
          body: RefreshIndicator(
            onRefresh: context.read<PlanDetailCubit>().load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                96,
              ),
              children: [
                if (s.loading || s.mutating)
                  const LinearProgressIndicator(minHeight: 3),
                NeuContainer(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          StatusPill(
                            plan.billingCycle == 'yearly'
                                ? 'Yearly'
                                : 'Monthly',
                            tone: PillTone.info,
                          ),
                          StatusPill('Order ${plan.planOrderId}'),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '₹ ${plan.price}',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(plan.description),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Plan limits',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text('A missing limit means unlimited.'),
                const SizedBox(height: AppSpacing.md),
                if (plan.limits.isEmpty && !s.loading)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: EmptyState(
                      title: 'No limits',
                      message: 'Every feature is unlimited on this plan.',
                      icon: LucideIcons.infinity,
                    ),
                  ),
                for (final l in plan.limits) ...[
                  AdminCard(
                    onTap: () => _limitForm(context, limit: l),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.label,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusPill(
                          l.isUnlimited ? 'Unlimited' : '${l.limitValue}',
                          tone: l.isUnlimited
                              ? PillTone.success
                              : PillTone.neutral,
                        ),
                        IconButton(
                          tooltip: 'Remove limit',
                          icon: const Icon(
                            LucideIcons.trash2,
                            size: 20,
                            color: AppColors.danger,
                          ),
                          onPressed: () => _removeLimit(context, l),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LimitSheet extends StatefulWidget {
  const _LimitSheet({required this.cubit, this.limit});
  final PlanDetailCubit cubit;
  final PlanLimit? limit;

  @override
  State<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<_LimitSheet> {
  late final _value = TextEditingController(
    text: widget.limit?.limitValue?.toString(),
  );
  late String? _code = widget.limit?.code;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  /// Parsed value (null = unlimited) or an error message.
  (int?, String?) _parse() {
    try {
      final v = parseOptionalInt(_value.text);
      if (v != null && v < 0) return (null, 'The limit cannot be negative.');
      if (widget.limit == null && _code == null) {
        return (null, 'Choose what to limit.');
      }
      return (v, null);
    } on FormatException {
      return (null, 'Enter a whole number, or leave empty for unlimited.');
    }
  }

  Future<void> _submit() async {
    final (value, err) = _parse();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final limit = widget.limit;
    final ok = limit == null
        ? await widget.cubit.addLimit(_code!, value)
        : await widget.cubit.editLimit(limit, value);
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
  Widget build(BuildContext context) {
    final types = widget.cubit.state.availableTypes;
    return FormSheet(
      title: widget.limit == null ? 'Add limit' : 'Edit ${widget.limit!.label}',
      busy: _busy,
      error: _error,
      onSubmit: _submit,
      children: [
        if (widget.limit == null) ...[
          ChoiceRow<String>(
            label: 'Limit for',
            options: {for (final t in types) t.code: t.label},
            value: _code,
            onChanged: (v) => setState(() => _code = v),
          ),
          gap,
        ],
        NeuTextField(
          controller: _value,
          label: 'Limit value',
          hint: 'Empty = unlimited',
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }
}
