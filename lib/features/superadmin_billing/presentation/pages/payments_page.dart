import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/invoice.dart';
import '../bloc/filters.dart';
import '../bloc/paged_cubit.dart';
import '../format.dart';
import '../widgets/paged_list.dart';

typedef PaymentsCubit = PagedCubit<PaymentEntry, PaymentsFilter>;

class PaymentsPage extends StatelessWidget {
  const PaymentsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider<PaymentsCubit>(
    create: (_) => sl<PaymentsCubit>()..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PaymentsCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Payments ledger')),
      body: PagedListView<PaymentEntry, PaymentsFilter>(
        emptyTitle: 'No payments yet',
        emptyMessage: 'Recorded payments and refunds appear here.',
        emptyIcon: LucideIcons.wallet,
        header: Column(
          children: [
            SearchField(
              hint: 'Reference, invoice no. or business',
              initial: cubit.filter.search,
              onChanged: (v) =>
                  cubit.setFilter(cubit.filter.copyWith(search: v)),
            ),
            FilterChips<String?>(
              options: const [
                ('All', null),
                ('Payments', 'PAYMENT'),
                ('Refunds', 'REFUND'),
              ],
              selected: cubit.filter.kind,
              onSelected: (k) => cubit.setFilter(
                k == null
                    ? cubit.filter.copyWith(clearKind: true)
                    : cubit.filter.copyWith(kind: k),
              ),
            ),
          ],
        ),
        itemBuilder: (context, p) => GestureDetector(
          onTap: p.invoiceId == null
              ? null
              : () => context.push('/sa/invoices/${p.invoiceId}'),
          child: NeuContainer(
            depth: NeuDepth.raisedSm,
            radius: AppRadius.md,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  p.isRefund ? LucideIcons.undo2 : LucideIcons.arrowDownToLine,
                  color: p.isRefund ? AppColors.danger : AppColors.success,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.businessName ?? '—',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${p.invoiceNumber ?? ''} · ${p.methodDisplay}',
                        style: const TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: 12.5,
                        ),
                      ),
                      if (p.reference.isNotEmpty)
                        Text(
                          p.reference,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      Text(
                        formatDateTime(p.paidAt),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${p.isRefund ? '−' : '+'}${formatMoney(p.amount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: p.isRefund
                        ? AppColors.dangerDark
                        : AppColors.successDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
