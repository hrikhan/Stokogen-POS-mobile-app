import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../../orders/domain/order_entities.dart';
import '../../../orders/presentation/widgets/order_widgets.dart';

/// Confirmation after the server accepted the order (shows server totals).
class OrderPlacedPage extends StatelessWidget {
  const OrderPlacedPage({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final currency = currencyOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              const SizedBox(height: AppSpacing.xl),
              const Center(
                child: NeuContainer(
                  radius: 48,
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Icon(
                    LucideIcons.circleCheck,
                    size: 44,
                    color: AppColors.success,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: Text(
                  'Order placed',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  order.number,
                  style: const TextStyle(
                    color: AppColors.brandStrong,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    StatusPill(order.type.label, icon: typeIcon(order.type)),
                    if (order.tables.isNotEmpty)
                      StatusPill(
                        'Table ${order.tableLabel}',
                        tone: PillTone.info,
                      ),
                    PaymentStatusPill(order.paymentStatus),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SectionCard(
                title: 'Totals',
                icon: LucideIcons.receipt,
                child: Column(
                  children: [
                    SummaryRow('Subtotal', order.subtotal.format(currency)),
                    if (order.discount.isPositive)
                      SummaryRow(
                        'Discount',
                        '-${order.discount.format(currency)}',
                        color: AppColors.successDark,
                      ),
                    if (order.tax.isPositive)
                      SummaryRow('Tax', order.tax.format(currency)),
                    if (order.serviceCharge.isPositive)
                      SummaryRow(
                        'Service charge',
                        order.serviceCharge.format(currency),
                      ),
                    if (order.deliveryCharge.isPositive)
                      SummaryRow(
                        'Delivery charge',
                        order.deliveryCharge.format(currency),
                      ),
                    const Divider(),
                    SummaryRow(
                      'Total',
                      order.payable.format(currency),
                      bold: true,
                    ),
                    SummaryRow(
                      'Due',
                      order.due.format(currency),
                      bold: true,
                      color: order.due.isPositive
                          ? AppColors.dangerDark
                          : AppColors.successDark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (order.due.isPositive) ...[
                NeuButton(
                  label: 'Take payment',
                  icon: LucideIcons.banknote,
                  onPressed: () => context.push('/orders/${order.id}/pay'),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Row(
                children: [
                  Expanded(
                    child: NeuButton(
                      label: 'Pre-bill',
                      icon: LucideIcons.receipt,
                      style: NeuButtonStyle.secondary,
                      onPressed: () =>
                          context.push('/orders/${order.id}/receipt'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: NeuButton(
                      label: 'View order',
                      icon: LucideIcons.clipboardList,
                      style: NeuButtonStyle.secondary,
                      onPressed: () => context.push('/orders/${order.id}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              NeuButton(
                label: 'New order',
                icon: LucideIcons.plus,
                style: NeuButtonStyle.secondary,
                onPressed: () => context.go('/'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
