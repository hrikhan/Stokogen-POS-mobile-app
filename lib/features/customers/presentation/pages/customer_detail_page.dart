import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/customer_entities.dart';
import '../customer_access.dart';
import '../customer_detail_cubit.dart';

class CustomerDetailPage extends StatelessWidget {
  const CustomerDetailPage({super.key, required this.customerId});
  final String customerId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<CustomerDetailCubit>(param1: customerId)..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final currency = context.select(
      (BranchCubit b) => b.state.selected?.currencyCode ?? '',
    );
    final canManage = canManageCustomers(user);

    return BlocConsumer<CustomerDetailCubit, CustomerDetailState>(
      listener: (context, s) {
        if (s.deleted) context.pop();
      },
      listenWhen: (p, c) => c.deleted && !p.deleted,
      builder: (context, s) {
        final cubit = context.read<CustomerDetailCubit>();
        final c = s.customer;
        return BlocListener<CustomerDetailCubit, CustomerDetailState>(
          listenWhen: (p, n) => n.toast != null && p.toast != n.toast,
          listener: (ctx, st) => showAppSnack(ctx, st.toast!),
          child: Scaffold(
            appBar: AppBar(
              title: Text(c?.fullName ?? 'Customer'),
              actions: [
                if (canManage && c != null)
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        final saved = await context.push<Customer>(
                          '/customers/form',
                          extra: c,
                        );
                        if (saved != null) cubit.load();
                      } else if (v == 'delete') {
                        _confirmDelete(context, cubit);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
              ],
            ),
            body: s.loading && c == null
                ? const SkeletonList(count: 4, itemHeight: 100)
                : c == null
                ? ErrorState(message: s.error ?? '', onRetry: cubit.load)
                : RefreshIndicator(
                    onRefresh: cubit.load,
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.metrics.pixels >
                            n.metrics.maxScrollExtent - 300) {
                          cubit.loadMoreTransactions();
                        }
                        return false;
                      },
                      child: ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          _Profile(customer: c),
                          const SizedBox(height: AppSpacing.lg),
                          _Loyalty(
                            state: s,
                            currency: currency,
                            canAdjust: canAdjustLoyalty(user),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Points history',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (s.transactions.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppSpacing.lg,
                              ),
                              child: Text(
                                'No points activity yet.',
                                style: TextStyle(color: AppColors.muted),
                              ),
                            )
                          else
                            for (final t in s.transactions) _TxRow(tx: t),
                          if (s.loadingMore)
                            const Padding(
                              padding: EdgeInsets.all(AppSpacing.lg),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CustomerDetailCubit cubit,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete customer?'),
        content: const Text(
          'Their order history is kept, but the profile is removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) cubit.delete();
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context) {
    Widget line(IconData i, String v) => v.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              children: [
                Icon(i, size: 16, color: AppColors.muted),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(v)),
              ],
            ),
          );
    return NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.brandSoft,
            child: Text(
              customer.initials,
              style: const TextStyle(
                color: AppColors.brandStrong,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.fullName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                line(LucideIcons.phone, customer.phone),
                line(LucideIcons.mail, customer.email),
                line(LucideIcons.mapPin, customer.address),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Loyalty extends StatelessWidget {
  const _Loyalty({
    required this.state,
    required this.currency,
    required this.canAdjust,
  });
  final CustomerDetailState state;
  final String currency;
  final bool canAdjust;

  @override
  Widget build(BuildContext context) {
    final c = state.customer!;
    final st = state.settings;
    final enabled = st?.isEnabled ?? false;
    final value = st?.valueOf(c.loyaltyPoints);

    return NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.star, color: AppColors.warning),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Loyalty points',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              if (st != null)
                StatusPill(
                  enabled ? 'Program on' : 'Program off',
                  tone: enabled ? PillTone.success : PillTone.neutral,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${c.loyaltyPoints}',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (value != null && enabled)
            Text(
              'Worth ${currency.isEmpty ? '' : '$currency '}${value.toStringAsFixed(2)} when redeemed',
              style: const TextStyle(color: AppColors.inkSoft),
            ),
          if (st != null && enabled) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Earns ${st.earnPoints} pt per ${st.earnPerAmount}'
              '${st.minRedeemPoints > 0 ? ' · min ${st.minRedeemPoints} to redeem' : ''}'
              ' · up to ${st.maxRedeemPercent}% of a bill',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          if (canAdjust) ...[
            const SizedBox(height: AppSpacing.lg),
            NeuButton(
              label: 'Adjust points',
              icon: LucideIcons.circlePlus,
              style: NeuButtonStyle.secondary,
              loading: state.adjusting,
              onPressed: () => _adjust(context),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _adjust(BuildContext context) async {
    final cubit = context.read<CustomerDetailCubit>();
    final points = TextEditingController();
    final note = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Adjust points'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NeuTextField(
              controller: points,
              label: 'Points (use − to deduct)',
              hint: '+50 or -20',
              keyboardType: const TextInputType.numberWithOptions(signed: true),
            ),
            const SizedBox(height: AppSpacing.md),
            NeuTextField(
              controller: note,
              label: 'Note (required)',
              hint: 'Welcome bonus',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              HapticFeedback.lightImpact();
              final ok = await cubit.adjust(
                int.tryParse(points.text.trim().replaceFirst('+', '')) ?? 0,
                note.text,
              );
              if (ok && c.mounted) Navigator.pop(c);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    points.dispose();
    note.dispose();
  }
}

class _TxRow extends StatelessWidget {
  const _TxRow({required this.tx});
  final LoyaltyTransaction tx;

  @override
  Widget build(BuildContext context) {
    final positive = tx.points >= 0;
    final when = tx.createdAt;
    final dateText = when == null
        ? ''
        : '${when.year}-${when.month.toString().padLeft(2, '0')}-${when.day.toString().padLeft(2, '0')} '
              '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: NeuContainer(
        depth: NeuDepth.raisedSm,
        radius: AppRadius.md,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Icon(
              positive ? LucideIcons.circlePlus : LucideIcons.circleMinus,
              color: positive ? AppColors.success : AppColors.danger,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.orderNumber.isEmpty
                        ? tx.type.label
                        : '${tx.type.label} · ${tx.orderNumber}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (tx.note.isNotEmpty)
                    Text(
                      tx.note,
                      style: const TextStyle(
                        color: AppColors.inkSoft,
                        fontSize: 12,
                      ),
                    ),
                  Text(
                    dateText,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${positive ? '+' : ''}${tx.points}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: positive
                        ? AppColors.successDark
                        : AppColors.dangerDark,
                  ),
                ),
                Text(
                  'bal ${tx.balanceAfter}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
