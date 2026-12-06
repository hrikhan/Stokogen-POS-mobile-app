import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/report_entities.dart';
import 'bar_chart.dart';
import 'money.dart';
import 'report_scaffold.dart';
import 'stat_widgets.dart';

// ---------------------------------------------------------------- Sales
class SalesReportView extends StatelessWidget {
  const SalesReportView({super.key});

  @override
  Widget build(BuildContext context) => ReportBody<SalesReport>(
    builder: (context, r) {
      final cur = r.currency.symbol;
      final s = r.summary;
      String m(String v) => Money.format(v, cur);
      return [
        KpiRow(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Net sales',
                value: m(s.netSales),
                icon: LucideIcons.banknote,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                label: 'Orders',
                value: '${s.orders}',
                icon: LucideIcons.receipt,
                accent: AppColors.violet,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        KpiRow(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Avg. order',
                value: m(s.averageOrderValue),
                icon: LucideIcons.scale,
                accent: AppColors.info,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                label: 'Outstanding',
                value: m(s.outstanding),
                icon: LucideIcons.clockAlert,
                accent: AppColors.warning,
              ),
            ),
          ],
        ),
        const SectionTitle('Sales trend'),
        NeuContainer(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: SimpleBarChart(
            data: [
              for (final p in r.series)
                BarDatum(_short(p.period), Money.value(p.netSales)),
            ],
            valueFormatter: (v) => Money.format('$v', cur),
          ),
        ),
        const SectionTitle('Breakdown'),
        NeuContainer(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              StatRow('Gross sales', m(s.grossSales)),
              StatRow('Discount', '-${m(s.discount)}'),
              StatRow('Tax', m(s.tax)),
              StatRow('Service charge', m(s.serviceCharge)),
              StatRow('Delivery charge', m(s.deliveryCharge)),
              const Divider(height: 20),
              StatRow('Net sales', m(s.netSales), bold: true),
              StatRow('Paid', m(s.paid), valueColor: AppColors.successDark),
              StatRow(
                'Outstanding',
                m(s.outstanding),
                valueColor: AppColors.warningDark,
              ),
            ],
          ),
        ),
        if (r.byOrderType.isNotEmpty) ...[
          const SectionTitle('By order type'),
          _BreakdownCard(rows: r.byOrderType, currency: cur),
        ],
        if (r.byPaymentStatus.isNotEmpty) ...[
          const SectionTitle('By payment status'),
          _BreakdownCard(rows: r.byPaymentStatus, currency: cur),
        ],
        if (r.byBranch.length > 1) ...[
          const SectionTitle('By branch'),
          _BreakdownCard(rows: r.byBranch, currency: cur, rawLabels: true),
        ],
      ];
    },
  );

  static String _short(String period) =>
      period.length >= 10 ? period.substring(5) : period;
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.rows,
    required this.currency,
    this.rawLabels = false,
  });
  final List<BreakdownRow> rows;
  final String currency;
  final bool rawLabels;

  @override
  Widget build(BuildContext context) => NeuContainer(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      children: [
        for (final r in rows)
          StatRow(
            '${rawLabels ? r.label : Money.label(r.label)} · ${r.orders} orders',
            r.amount == null ? '' : Money.format(r.amount, currency),
          ),
      ],
    ),
  );
}

// ------------------------------------------------------------- Payments
class PaymentsReportView extends StatelessWidget {
  const PaymentsReportView({super.key});

  @override
  Widget build(BuildContext context) => ReportBody<PaymentsReport>(
    builder: (context, r) {
      final cur = r.currency.symbol;
      String m(String v) => Money.format(v, cur);
      return [
        KpiRow(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Collected',
                value: m(r.completed),
                icon: LucideIcons.circleCheck,
                accent: AppColors.success,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                label: 'Payments',
                value: '${r.payments}',
                icon: LucideIcons.creditCard,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        KpiRow(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Pending',
                value: m(r.pending),
                icon: LucideIcons.clock,
                accent: AppColors.warning,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                label: 'Refunded',
                value: m(r.refunded),
                icon: LucideIcons.undo2,
                accent: AppColors.danger,
              ),
            ),
          ],
        ),
        const SectionTitle('By payment method'),
        for (final p in r.byMethod) ...[
          NeuContainer(
            depth: NeuDepth.raisedSm,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        Money.label(p.method),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    StatusPill('${p.count} payments'),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                StatRow(
                  'Completed',
                  m(p.completed),
                  valueColor: AppColors.successDark,
                ),
                if (Money.value(p.pending) > 0)
                  StatRow('Pending', m(p.pending)),
                if (Money.value(p.refunded) > 0)
                  StatRow(
                    'Refunded',
                    m(p.refunded),
                    valueColor: AppColors.dangerDark,
                  ),
                if (Money.value(p.failed) > 0)
                  StatRow(
                    'Failed',
                    m(p.failed),
                    valueColor: AppColors.dangerDark,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ];
    },
  );
}

// ------------------------------------------------------------ Top items
class TopItemsReportView extends StatelessWidget {
  const TopItemsReportView({super.key});

  @override
  Widget build(BuildContext context) => ReportBody<TopItemsReport>(
    builder: (context, r) {
      final cur = r.currency.symbol;
      final maxRev = r.items
          .map((e) => Money.value(e.revenue))
          .fold<double>(0, (a, b) => b > a ? b : a);
      return [
        for (var i = 0; i < r.items.length; i++) ...[
          NeuContainer(
            depth: NeuDepth.raisedSm,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.brandSoft,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: AppColors.brandStrong,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.items[i].name,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${r.items[i].quantity} sold · ${r.items[i].orders} orders',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          minHeight: 5,
                          value: maxRev <= 0
                              ? 0
                              : Money.value(r.items[i].revenue) / maxRev,
                          backgroundColor: AppColors.line,
                          color: AppColors.brand,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  Money.format(r.items[i].revenue, cur),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ];
    },
  );
}

// ------------------------------------------------------------ Inventory
class InventoryReportView extends StatelessWidget {
  const InventoryReportView({super.key});

  @override
  Widget build(BuildContext context) => ReportBody<InventoryReport>(
    showToday: false,
    builder: (context, r) {
      final cur = r.currency.symbol;
      String m(String v) => Money.format(v, cur);
      return [
        KpiCard(
          label: 'Stock value',
          value: m(r.stockValue),
          icon: LucideIcons.warehouse,
          accent: AppColors.info,
        ),
        if (r.lowStock.isNotEmpty) ...[
          SectionTitle(
            'Low stock',
            trailing: StatusPill(
              '${r.lowStock.length}',
              tone: PillTone.warning,
            ),
          ),
          for (final l in r.lowStock) ...[
            NeuContainer(
              depth: NeuDepth.raisedSm,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.triangleAlert,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.ingredient,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          l.warehouse,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_trim(l.quantity)} ${l.unit}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.dangerDark,
                        ),
                      ),
                      Text(
                        'min ${_trim(l.reorderLevel)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        if (r.byWarehouse.isNotEmpty) ...[
          const SectionTitle('By warehouse'),
          NeuContainer(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                for (final w in r.byWarehouse)
                  StatRow('${w.warehouse} · ${w.items} items', m(w.stockValue)),
              ],
            ),
          ),
        ],
        if (r.movements.isNotEmpty) ...[
          const SectionTitle('Stock movements'),
          NeuContainer(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                for (final mv in r.movements)
                  StatRow('${Money.label(mv.type)} · ${mv.count}', m(mv.value)),
              ],
            ),
          ),
        ],
        if (r.topWastage.isNotEmpty) ...[
          const SectionTitle('Top wastage'),
          NeuContainer(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                for (final w in r.topWastage)
                  StatRow(
                    '${w.ingredient} · ${_trim(w.quantity)} ${w.unit}',
                    m(w.value),
                    valueColor: AppColors.dangerDark,
                  ),
              ],
            ),
          ),
        ],
      ];
    },
  );

  static String _trim(String q) {
    final n = double.tryParse(q);
    if (n == null) return q;
    return n == n.roundToDouble()
        ? n.toStringAsFixed(0)
        : n.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
  }
}

// ------------------------------------------------------------ Purchases
class PurchasesReportView extends StatelessWidget {
  const PurchasesReportView({super.key});

  @override
  Widget build(BuildContext context) => ReportBody<PurchasesReport>(
    builder: (context, r) {
      final cur = r.currency.symbol;
      String m(String v) => Money.format(v, cur);
      return [
        KpiRow(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Total purchases',
                value: m(r.total),
                icon: LucideIcons.shoppingBag,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                label: 'Due to suppliers',
                value: m(r.due),
                icon: LucideIcons.clockAlert,
                accent: AppColors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        KpiCard(
          label: 'Paid',
          value: m(r.paid),
          icon: LucideIcons.circleCheck,
          accent: AppColors.success,
          footer: Text(
            '${r.purchaseOrders} purchase orders',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        if (r.bySupplier.isNotEmpty) ...[
          const SectionTitle('By supplier'),
          for (final s in r.bySupplier) ...[
            NeuContainer(
              depth: NeuDepth.raisedSm,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.supplier,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      StatusPill('${s.purchaseOrders} POs'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  StatRow('Total', m(s.total)),
                  StatRow('Paid', m(s.paid), valueColor: AppColors.successDark),
                  StatRow(
                    'Due',
                    m(s.due),
                    valueColor: Money.value(s.due) > 0
                        ? AppColors.dangerDark
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
        if (r.byStatus.isNotEmpty) ...[
          const SectionTitle('By status'),
          NeuContainer(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                for (final s in r.byStatus)
                  StatRow(
                    '${Money.label(s.status)} · ${s.purchaseOrders}',
                    m(s.total),
                  ),
              ],
            ),
          ),
        ],
      ];
    },
  );
}
