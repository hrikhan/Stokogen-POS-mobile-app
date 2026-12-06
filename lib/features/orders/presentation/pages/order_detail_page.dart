import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/order_entities.dart';
import '../order_access.dart';
import '../order_detail_cubit.dart';
import '../widgets/order_widgets.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<OrderDetailCubit>(param1: orderId)..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final canManage = canManageOrders(
      context.select((AuthBloc b) => b.state.user),
    );
    final currency = currencyOf(context);

    return BlocConsumer<OrderDetailCubit, OrderDetailState>(
      listenWhen: (p, c) =>
          (c.toast != null && p.toast != c.toast) ||
          c.status == OrderDetailStatus.deleted,
      listener: (context, s) {
        if (s.status == OrderDetailStatus.deleted) {
          showAppSnack(context, 'Order deleted');
          context.pop();
          return;
        }
        showAppSnack(context, s.toast!, error: s.toastIsError);
      },
      builder: (context, s) {
        final cubit = context.read<OrderDetailCubit>();
        final order = s.order;
        return Scaffold(
          appBar: AppBar(
            title: Text(order?.number ?? 'Order'),
            actions: [
              if (order != null)
                PopupMenuButton<String>(
                  icon: const Icon(LucideIcons.ellipsisVertical),
                  onSelected: (v) => _menu(context, v, order),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'receipt',
                      child: Text('View receipt'),
                    ),
                    if (order.shareUrl != null)
                      const PopupMenuItem(
                        value: 'link',
                        child: Text('Share invoice link'),
                      ),
                    if (canManage)
                      const PopupMenuItem(
                        value: 'email',
                        child: Text('Email receipt'),
                      ),
                    if (canManage)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit order'),
                      ),
                    if (canManage)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete order',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          body: switch (s.status) {
            OrderDetailStatus.loading => const SkeletonList(
              itemHeight: 120,
              count: 4,
            ),
            OrderDetailStatus.error => ErrorState(
              message: s.error ?? '',
              onRetry: cubit.load,
            ),
            OrderDetailStatus.deleted => const SizedBox.shrink(),
            OrderDetailStatus.ready => RefreshIndicator(
              onRefresh: () => cubit.load(silent: true),
              child: _Body(
                order: order!,
                currency: currency,
                canManage: canManage,
                busy: s.busy,
              ),
            ),
          },
          bottomNavigationBar:
              order == null || s.status != OrderDetailStatus.ready
              ? null
              : _ActionBar(order: order, canManage: canManage),
        );
      },
    );
  }

  Future<void> _menu(BuildContext context, String v, Order order) async {
    final cubit = context.read<OrderDetailCubit>();
    switch (v) {
      case 'receipt':
        context.push('/orders/${order.id}/receipt');
      case 'link':
        await SharePlus.instance.share(
          ShareParams(text: 'Invoice ${order.number}: ${order.shareUrl}'),
        );
      case 'email':
        final email = await _askEmail(context, order.customer == null);
        if (email != null) {
          cubit.emailReceipt(email: email.isEmpty ? null : email);
        }
      case 'edit':
        await context.push('/pos/edit', extra: order);
        if (context.mounted) cubit.load(silent: true);
      case 'delete':
        final ok = await confirmDialog(
          context,
          title: 'Delete order?',
          message:
              'This removes its payments and kitchen ticket, returns stock and loyalty points and frees its tables.',
          confirmLabel: 'Delete',
          danger: true,
        );
        if (ok) cubit.delete();
    }
  }

  /// Returns the typed address ('' = use customer's email) or null if cancelled.
  Future<String?> _askEmail(BuildContext context, bool required) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Email receipt'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: required
                ? 'customer@email.com'
                : 'Leave empty to use the customer\'s email',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.order,
    required this.currency,
    required this.canManage,
    required this.busy,
  });
  final Order order;
  final String currency;
  final bool canManage;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderDetailCubit>();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        NeuContainer(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(typeIcon(order.type), color: AppColors.brand),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    order.type.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  PaymentStatusPill(order.paymentStatus),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                formatDateTime(order.createdAt),
                style: const TextStyle(color: AppColors.muted),
              ),
              if (order.guestCount != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${order.guestCount} guest${order.guestCount == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              if (order.waiterName != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Waiter: ${order.waiterName}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              if (order.customer != null) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Icon(
                      LucideIcons.user,
                      size: 16,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${order.customer!.name}${order.customer!.phone.isEmpty ? '' : ' · ${order.customer!.phone}'}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    StatusPill(
                      '${order.customer!.loyaltyPoints} pts',
                      tone: PillTone.info,
                      icon: LucideIcons.star,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (order.tables.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            title: 'Tables',
            icon: LucideIcons.armchair,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final t in order.tables)
                      StatusPill(
                        '${t.number} · ${t.isOccupied ? 'Occupied' : 'Free'}',
                        tone: t.isOccupied ? PillTone.danger : PillTone.success,
                      ),
                  ],
                ),
                if (canManage && order.hasOccupiedTables) ...[
                  const SizedBox(height: AppSpacing.md),
                  NeuButton(
                    label: 'Release tables',
                    icon: LucideIcons.doorOpen,
                    style: NeuButtonStyle.secondary,
                    loading: busy,
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: 'Release tables?',
                        message:
                            'Only release once the guests have left and the food is served.',
                        confirmLabel: 'Release',
                      );
                      if (ok) cubit.releaseTables();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Items',
          icon: LucideIcons.utensils,
          child: Column(
            children: [
              for (final l in order.items)
                _LineTile(line: l, currency: currency),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Summary',
          icon: LucideIcons.receipt,
          child: Column(
            children: [
              SummaryRow('Subtotal', order.subtotal.format(currency)),
              if (order.discount.isPositive)
                SummaryRow(
                  'Discount${order.offerCode == null ? '' : ' (${order.offerCode})'}',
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
              SummaryRow('Total', order.payable.format(currency), bold: true),
              SummaryRow(
                'Paid',
                order.paid.format(currency),
                color: AppColors.successDark,
              ),
              SummaryRow(
                'Due',
                order.due.format(currency),
                bold: true,
                color: order.due.isPositive
                    ? AppColors.dangerDark
                    : AppColors.successDark,
              ),
              if (order.notes.isNotEmpty) ...[
                const Divider(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Note: ${order.notes}'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionCard(
          title: 'Payments',
          icon: LucideIcons.wallet,
          child: order.payments.isEmpty
              ? const Text('No payments yet.')
              : Column(
                  children: [
                    for (final p in order.payments)
                      _PaymentTile(
                        payment: p,
                        currency: currency,
                        canRefund: canManage && p.isCompleted,
                        onRefund: () async {
                          final ok = await confirmDialog(
                            context,
                            title: 'Refund payment?',
                            message:
                                'Refund ${p.amount.format(currency)} (${p.method.label})?'
                                '${p.method == PaymentMethod.loyaltyPoints ? ' The points are returned to the customer.' : ''}',
                            confirmLabel: 'Refund',
                            danger: true,
                          );
                          if (ok) cubit.refund(p.id);
                        },
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile({required this.line, required this.currency});
  final OrderLine line;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final extras = [
      ...line.modifiers.map((m) => '${m.group}: ${m.name}'),
      ..._groupAddons(line.addons),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${line.quantity}×',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandStrong,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  line.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                line.totalPrice.format(currency),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (extras.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 30, top: 2),
              child: Text(
                extras.join(' · '),
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            ),
          if ((line.note ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 30, top: 2),
              child: Text(
                '“${line.note}”',
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontSize: 12.5,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 30, top: 6),
            child: StatusPill(
              'Kitchen: ${line.kitchenStatus.label}',
              tone: lineTone(line.kitchenStatus),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _groupAddons(List<LineAddon> addons) {
    final counts = <String, int>{};
    for (final a in addons) {
      counts[a.name] = (counts[a.name] ?? 0) + 1;
    }
    return [
      for (final e in counts.entries)
        e.value > 1 ? '${e.key} ×${e.value}' : e.key,
    ];
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.payment,
    required this.currency,
    required this.canRefund,
    required this.onRefund,
  });
  final Payment payment;
  final String currency;
  final bool canRefund;
  final VoidCallback onRefund;

  @override
  Widget build(BuildContext context) {
    final tone = switch (payment.status) {
      PaymentRecordStatus.completed => PillTone.success,
      PaymentRecordStatus.pending => PillTone.warning,
      PaymentRecordStatus.failed => PillTone.danger,
      PaymentRecordStatus.refunded => PillTone.info,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.method == PaymentMethod.loyaltyPoints
                      ? 'Loyalty points (${payment.loyaltyPoints})'
                      : payment.method.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  [
                    formatDateTime(payment.createdAt),
                    if (payment.reference.isNotEmpty) payment.reference,
                  ].join(' · '),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                payment.amount.format(currency),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              StatusPill(payment.status.label, tone: tone),
            ],
          ),
          if (canRefund)
            IconButton(
              tooltip: 'Refund',
              icon: const Icon(
                LucideIcons.undo2,
                size: 20,
                color: AppColors.danger,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                onRefund();
              },
            ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.order, required this.canManage});
  final Order order;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderDetailCubit>();
    final canPay =
        canManage &&
        order.due.isPositive &&
        order.paymentStatus != PaymentStatus.refunded;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: NeuButton(
                label: 'Receipt',
                icon: LucideIcons.receipt,
                style: NeuButtonStyle.secondary,
                onPressed: () => context.push('/orders/${order.id}/receipt'),
              ),
            ),
            if (canPay) ...[
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: NeuButton(
                  label: 'Take payment',
                  icon: LucideIcons.banknote,
                  onPressed: () async {
                    await context.push('/orders/${order.id}/pay');
                    if (context.mounted) cubit.load(silent: true);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
