import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/invoice.dart';
import '../bloc/paged_cubit.dart';
import '../format.dart';
import '../widgets/common.dart';
import '../widgets/paged_list.dart';

typedef InvoicesCubit = PagedCubit<Invoice, InvoiceFilter>;

/// Full invoice list. With [planRequestsOnly] it is the plan-requests inbox
/// (unpaid / partially paid PLAN_REQUEST invoices).
class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key, this.planRequestsOnly = false});
  final bool planRequestsOnly;

  @override
  Widget build(BuildContext context) => BlocProvider<InvoicesCubit>(
    create: (_) =>
        (planRequestsOnly
              ? sl<InvoicesCubit>(param1: _inbox)
              : sl<InvoicesCubit>(param1: const InvoiceFilter()))
          ..load(),
    child: _View(planRequestsOnly: planRequestsOnly),
  );

  static const _inbox = InvoiceFilter(
    statuses: [InvoiceStatus.unpaid, InvoiceStatus.partiallyPaid],
    kind: 'PLAN_REQUEST',
  );
}

enum _StatusTab { all, unpaid, partial, paid, overdue, closed }

class _View extends StatelessWidget {
  const _View({required this.planRequestsOnly});
  final bool planRequestsOnly;

  _StatusTab _tab(InvoiceFilter f) {
    if (f.overdue) return _StatusTab.overdue;
    if (f.statuses.isEmpty) return _StatusTab.all;
    if (f.statuses.length > 1) return _StatusTab.closed;
    return switch (f.statuses.first) {
      InvoiceStatus.unpaid => _StatusTab.unpaid,
      InvoiceStatus.partiallyPaid => _StatusTab.partial,
      InvoiceStatus.paid => _StatusTab.paid,
      _ => _StatusTab.closed,
    };
  }

  InvoiceFilter _apply(InvoiceFilter f, _StatusTab t) => switch (t) {
    _StatusTab.all => f.copyWith(statuses: [], overdue: false),
    _StatusTab.unpaid => f.copyWith(
      statuses: [InvoiceStatus.unpaid],
      overdue: false,
    ),
    _StatusTab.partial => f.copyWith(
      statuses: [InvoiceStatus.partiallyPaid],
      overdue: false,
    ),
    _StatusTab.paid => f.copyWith(
      statuses: [InvoiceStatus.paid],
      overdue: false,
    ),
    _StatusTab.overdue => f.copyWith(statuses: [], overdue: true),
    _StatusTab.closed => f.copyWith(
      statuses: [InvoiceStatus.voided, InvoiceStatus.refunded],
      overdue: false,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InvoicesCubit>();
    return Scaffold(
      appBar: AppBar(
        title: Text(planRequestsOnly ? 'Plan requests' : 'Invoices'),
        actions: [
          if (!planRequestsOnly)
            IconButton(
              tooltip: 'Payments ledger',
              icon: const Icon(LucideIcons.listChecks),
              onPressed: () => context.push('/sa/payments'),
            ),
        ],
      ),
      body: BlocBuilder<InvoicesCubit, PagedState<Invoice>>(
        buildWhen: (p, c) => p.status != c.status,
        builder: (context, s) => PagedListView<Invoice, InvoiceFilter>(
          emptyTitle: planRequestsOnly
              ? 'No open plan requests'
              : 'No invoices found',
          emptyMessage: planRequestsOnly
              ? 'When a business requests a plan it will appear here until it is paid or rejected.'
              : 'Try another filter or search.',
          emptyIcon: LucideIcons.receipt,
          header: Column(
            children: [
              if (!planRequestsOnly) ...[
                SearchField(
                  hint: 'Invoice no., business or owner email',
                  initial: cubit.filter.search,
                  onChanged: (v) =>
                      cubit.setFilter(cubit.filter.copyWith(search: v)),
                ),
                FilterChips<_StatusTab>(
                  options: const [
                    ('All', _StatusTab.all),
                    ('Unpaid', _StatusTab.unpaid),
                    ('Partial', _StatusTab.partial),
                    ('Paid', _StatusTab.paid),
                    ('Overdue', _StatusTab.overdue),
                    ('Void / refunded', _StatusTab.closed),
                  ],
                  selected: _tab(cubit.filter),
                  onSelected: (t) => cubit.setFilter(_apply(cubit.filter, t)),
                ),
                FilterChips<String?>(
                  options: const [
                    ('Any kind', null),
                    ('Subscription', 'SUBSCRIPTION'),
                    ('Plan request', 'PLAN_REQUEST'),
                  ],
                  selected: cubit.filter.kind,
                  onSelected: (k) => cubit.setFilter(
                    k == null
                        ? cubit.filter.copyWith(clearKind: true)
                        : cubit.filter.copyWith(kind: k),
                  ),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.info,
                        size: 16,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${s.status == PagedStatus.success ? cubit.state.total : 0} open · record the full payment to start the plan, or void to reject.',
                          style: const TextStyle(
                            color: AppColors.inkSoft,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          itemBuilder: (context, inv) => InvoiceTile(
            invoice: inv,
            onTap: () async {
              await context.push('/sa/invoices/${inv.id}');
              cubit.refresh();
            },
          ),
        ),
      ),
    );
  }
}

class InvoiceTile extends StatelessWidget {
  const InvoiceTile({super.key, required this.invoice, required this.onTap});
  final Invoice invoice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final i = invoice;
    return GestureDetector(
      onTap: onTap,
      child: NeuContainer(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    i.number,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (i.isPlanRequest)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: StatusPill('Request', tone: PillTone.info),
                  ),
                StatusPill(i.status.label, tone: invoiceTone(i.status)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              i.businessName,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${i.planName} · ${i.billingCycle}',
              style: const TextStyle(color: AppColors.inkSoft, fontSize: 12.5),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Text(
                  formatMoney(i.total, i.symbol),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (i.status.isOpen) ...[
                  const SizedBox(width: 8),
                  Text(
                    'due ${formatMoney(i.balance, i.symbol)}',
                    style: const TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 12.5,
                    ),
                  ),
                ],
                const Spacer(),
                if (i.isOverdue)
                  const StatusPill(
                    'Overdue',
                    tone: PillTone.danger,
                    icon: LucideIcons.clockAlert,
                  )
                else
                  Text(
                    'Due ${formatDateOnly(i.dueDate)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
