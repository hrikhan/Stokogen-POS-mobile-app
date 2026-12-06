import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../reports/presentation/widgets/money.dart';
import '../../../reports/presentation/widgets/stat_widgets.dart';
import '../../domain/entities/billing_entities.dart';
import '../../domain/usecases/settings_usecases.dart';
import '../cubit/plan_request_cubit.dart';

class RequestPlanPage extends StatelessWidget {
  const RequestPlanPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PlanRequestCubit(
      plans: sl<GetPlans>(),
      validate: sl<ValidateCoupon>(),
      request: sl<RequestPlan>(),
    )..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _coupon = TextEditingController();

  @override
  void dispose() {
    _coupon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlanRequestCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Request a plan')),
      body: BlocConsumer<PlanRequestCubit, PlanRequestState>(
        listenWhen: (p, c) => p.created != c.created && c.created != null,
        listener: (context, s) async {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (c) => AlertDialog(
              icon: const Icon(
                LucideIcons.circleCheck,
                color: AppColors.success,
                size: 40,
              ),
              title: const Text('Plan requested'),
              content: Text(
                'Invoice ${s.created!.number} was created and emailed to you. Pay it using the instructions in Billing; your plan starts once it is fully paid.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
          if (context.mounted) context.pop(true);
        },
        builder: (context, s) {
          if (s.loading) return const SkeletonList(count: 3, itemHeight: 120);
          if (s.plans.isEmpty) {
            return ErrorState(
              message: s.error ?? 'No plans are available right now.',
              onRetry: cubit.load,
            );
          }
          final plan = s.selected;
          final price = s.coupon?.finalPrice ?? plan?.price;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    for (final p in s.plans) ...[
                      _PlanTile(
                        plan: p,
                        selected: p.id == plan?.id,
                        onTap: () {
                          _coupon.clear();
                          cubit.select(p);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (plan != null) ...[
                      const SectionTitle('Coupon code'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: NeuTextField(
                              controller: _coupon,
                              hint: 'Optional',
                              prefixIcon: LucideIcons.ticket,
                              errorText: s.couponError,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          NeuButton(
                            label: 'Apply',
                            expand: false,
                            style: NeuButtonStyle.secondary,
                            loading: s.checkingCoupon,
                            onPressed: () => cubit.applyCoupon(_coupon.text),
                          ),
                        ],
                      ),
                      if (s.coupon != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.successSoft,
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.circleCheck,
                                size: 18,
                                color: AppColors.successDark,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  '${s.coupon!.code}: you save ${Money.format(s.coupon!.discountAmount, s.coupon!.currencySymbol)}',
                                  style: const TextStyle(
                                    color: AppColors.successDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(LucideIcons.x, size: 18),
                                onPressed: () {
                                  _coupon.clear();
                                  cubit.removeCoupon();
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    if (s.error != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        s.error!,
                        style: const TextStyle(color: AppColors.dangerDark),
                      ),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: NeuButton(
                    label: plan == null
                        ? 'Select a plan'
                        : 'Request · ${Money.format(price, s.coupon?.currencySymbol ?? '₹')}',
                    icon: LucideIcons.send,
                    loading: s.submitting,
                    onPressed: plan == null ? null : cubit.submit,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.plan,
    required this.selected,
    required this.onTap,
  });
  final PlanOption plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: NeuContainer(
      depth: selected ? NeuDepth.inset : NeuDepth.raised,
      borderColor: selected ? AppColors.brand : null,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              StatusPill(Money.label(plan.billingCycle), tone: PillTone.info),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Money.format(plan.price, '₹'),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.brandStrong,
            ),
          ),
          if (plan.description != null) ...[
            const SizedBox(height: 4),
            Text(plan.description!),
          ],
          if (plan.limits.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final l in plan.limits)
                  StatusPill('${l.label}: ${l.unlimited ? '∞' : l.value}'),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
