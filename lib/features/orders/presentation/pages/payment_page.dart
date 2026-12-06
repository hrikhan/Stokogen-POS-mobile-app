import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/money.dart';
import '../../domain/order_entities.dart';
import '../payment_cubit.dart';
import '../widgets/order_widgets.dart';

class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PaymentCubit>(param1: orderId)..load(),
    child: const _View(),
  );
}

const _moneyMethods = [
  PaymentMethod.cash,
  PaymentMethod.card,
  PaymentMethod.mobileBanking,
  PaymentMethod.bankTransfer,
  PaymentMethod.other,
];

IconData _methodIcon(PaymentMethod m) => switch (m) {
  PaymentMethod.cash => LucideIcons.banknote,
  PaymentMethod.card => LucideIcons.creditCard,
  PaymentMethod.mobileBanking => LucideIcons.smartphone,
  PaymentMethod.bankTransfer => LucideIcons.landmark,
  PaymentMethod.loyaltyPoints => LucideIcons.star,
  PaymentMethod.other => LucideIcons.wallet,
};

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _amount = TextEditingController();
  final _tendered = TextEditingController();
  final _points = TextEditingController();
  final _reference = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _amount.dispose();
    _tendered.dispose();
    _points.dispose();
    _reference.dispose();
    super.dispose();
  }

  /// Keeps the amount field in step with cubit-computed values (e.g. after points change).
  void _syncAmount(PaymentState s) {
    if (_amount.text != s.amountText) {
      _amount.value = TextEditingValue(
        text: s.amountText,
        selection: TextSelection.collapsed(offset: s.amountText.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = currencyOf(context);
    return BlocConsumer<PaymentCubit, PaymentState>(
      listener: (context, s) {
        if (s.status == PaymentFormStatus.ready && !_seeded) {
          _seeded = true;
        }
        _syncAmount(s);
        if (s.status == PaymentFormStatus.done) {
          showAppSnack(context, 'Payment recorded');
          final o = s.order;
          if (o != null && o.due.isZero) {
            context.pushReplacement('/orders/${o.id}/receipt');
          } else {
            context.pop(true);
          }
        }
      },
      builder: (context, s) {
        final cubit = context.read<PaymentCubit>();
        final order = s.order;
        return Scaffold(
          appBar: AppBar(title: const Text('Take payment')),
          body: switch (s.status) {
            PaymentFormStatus.loading => const SkeletonList(
              itemHeight: 110,
              count: 3,
            ),
            PaymentFormStatus.error => ErrorState(
              message: s.error ?? '',
              onRetry: cubit.load,
            ),
            _ =>
              order == null
                  ? const SizedBox.shrink()
                  : _form(context, s, order, currency),
          },
        );
      },
    );
  }

  Widget _form(
    BuildContext context,
    PaymentState s,
    Order order,
    String currency,
  ) {
    final cubit = context.read<PaymentCubit>();
    final busy = s.status == PaymentFormStatus.submitting;
    final rules = s.rules;
    final isCash = s.method == PaymentMethod.cash;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        NeuContainer(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.number,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  PaymentStatusPill(order.paymentStatus),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              SummaryRow('Total', order.payable.format(currency)),
              SummaryRow(
                'Paid',
                order.paid.format(currency),
                color: AppColors.successDark,
              ),
              SummaryRow(
                'Due',
                order.due.format(currency),
                bold: true,
                color: AppColors.dangerDark,
              ),
            ],
          ),
        ),
        if (rules != null && order.customer != null) ...[
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            title: 'Pay with loyalty points',
            icon: LucideIcons.star,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${order.customer!.name} has ${order.customer!.loyaltyPoints} points '
                  '(1 point = ${rules.pointValue.format(currency)}).',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  rules.maxPoints <= 0
                      ? 'No points can be used on this order.'
                      : 'Use ${rules.minPoints > 0 ? '${rules.minPoints}–' : 'up to '}${rules.maxPoints} points on this order.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (rules.maxPoints > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  NeuTextField(
                    controller: _points,
                    label: 'Points to use',
                    hint: '0',
                    prefixIcon: LucideIcons.star,
                    keyboardType: TextInputType.number,
                    onChanged: cubit.setPoints,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.points > 0
                                ? 'Worth ${s.pointsValue.format(currency)}'
                                : '',
                            style: const TextStyle(
                              color: AppColors.successDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            _points.text = '${rules.maxPoints}';
                            cubit.setPoints('${rules.maxPoints}');
                          },
                          child: const Text('Use max'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (s.pointsCoverAll)
          const _Info(
            'The points cover the whole bill. No other payment is needed.',
          )
        else ...[
          SectionCard(
            title: s.points > 0 ? 'Pay the rest with' : 'Payment method',
            icon: LucideIcons.wallet,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final m in _moneyMethods)
                      ChoiceChip(
                        avatar: Icon(
                          _methodIcon(m),
                          size: 18,
                          color: s.method == m
                              ? AppColors.brandStrong
                              : AppColors.muted,
                        ),
                        label: Text(m.label),
                        selected: s.method == m,
                        showCheckmark: false,
                        selectedColor: AppColors.brandSoft,
                        onSelected: (_) => cubit.setMethod(m),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuTextField(
                  controller: _amount,
                  label: 'Amount',
                  hint: '0.00',
                  prefixIcon: LucideIcons.coins,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: cubit.setAmount,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: cubit.payAllDue,
                    child: const Text('Pay full due'),
                  ),
                ),
                if (isCash) ...[
                  NeuTextField(
                    controller: _tendered,
                    label: 'Cash received (optional)',
                    hint: 'e.g. 1000',
                    prefixIcon: LucideIcons.hand,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: cubit.setTendered,
                  ),
                  if (s.change.isPositive)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: _Info(
                        'Change to give back: ${s.change.format(currency)}',
                        success: true,
                      ),
                    ),
                ] else ...[
                  NeuTextField(
                    controller: _reference,
                    label: 'Reference (optional)',
                    hint: 'Transaction / receipt no.',
                    prefixIcon: LucideIcons.hash,
                    onChanged: cubit.setReference,
                  ),
                ],
              ],
            ),
          ),
        ],
        if (s.error != null) ...[
          const SizedBox(height: AppSpacing.md),
          _Info(s.error!, danger: true),
        ],
        const SizedBox(height: AppSpacing.xl),
        NeuButton(
          label: s.pointsCoverAll
              ? 'Pay with points'
              : 'Record ${Money.tryParseInput(s.amountText)?.format(currency) ?? ''} payment',
          icon: LucideIcons.check,
          loading: busy,
          onPressed: cubit.submit,
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.text, {this.danger = false, this.success = false});
  final String text;
  final bool danger;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = danger
        ? (AppColors.dangerSoft, AppColors.dangerDark, LucideIcons.circleAlert)
        : success
        ? (
            AppColors.successSoft,
            AppColors.successDark,
            LucideIcons.circleCheck,
          )
        : (AppColors.brandSoft, AppColors.brandStrong, LucideIcons.info);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.mdAll),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: fg,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
