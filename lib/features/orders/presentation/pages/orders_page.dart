import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/order_entities.dart';
import '../order_access.dart';
import '../orders_cubit.dart';
import '../widgets/order_widgets.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branch = context.watch<BranchCubit>().state.selected;
    if (branch == null) return const Scaffold(body: SkeletonList());
    return BlocProvider(
      key: ValueKey(branch.id),
      create: (_) => sl<OrdersCubit>(param1: branch.id)..load(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final canManage = canManageOrders(
      context.select((AuthBloc b) => b.state.user),
    );
    final currency = currencyOf(context);

    return BlocConsumer<OrdersCubit, OrdersState>(
      listenWhen: (p, c) => c.toast != null && p.toast != c.toast,
      listener: (c, s) => showAppSnack(c, s.toast!, error: true),
      builder: (context, s) {
        final cubit = context.read<OrdersCubit>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Orders'),
            actions: const [BranchChip()],
          ),
          floatingActionButton: canManage
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.white,
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('New order'),
                  onPressed: () => context.push('/pos'),
                )
              : null,
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: NeuTextField(
                  hint: 'Search order no., customer, table, item',
                  prefixIcon: LucideIcons.search,
                  onChanged: cubit.onSearch,
                ),
              ),
              _FilterRow(
                children: [
                  _Chip(
                    'All',
                    s.query.paymentStatus == null,
                    () => cubit.setPaymentFilter(null),
                  ),
                  for (final p in PaymentStatus.values)
                    _Chip(
                      p.label,
                      s.query.paymentStatus == p,
                      () => cubit.setPaymentFilter(p),
                    ),
                ],
              ),
              _FilterRow(
                children: [
                  _Chip(
                    'Any type',
                    s.query.type == null,
                    () => cubit.setTypeFilter(null),
                  ),
                  for (final t in OrderType.values)
                    _Chip(
                      t.label,
                      s.query.type == t,
                      () => cubit.setTypeFilter(t),
                    ),
                ],
              ),
              Expanded(
                child: switch (s.status) {
                  OrdersStatus.loading => const SkeletonList(itemHeight: 96),
                  OrdersStatus.error => ErrorState(
                    message: s.error ?? '',
                    onRetry: cubit.load,
                  ),
                  OrdersStatus.ready => RefreshIndicator(
                    onRefresh: () => cubit.load(refresh: true),
                    child: s.items.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: 360,
                                child: EmptyState(
                                  icon: LucideIcons.clipboardList,
                                  title: 'No orders found',
                                  message:
                                      s.query.search.isNotEmpty ||
                                          s.query.paymentStatus != null ||
                                          s.query.type != null
                                      ? 'Try clearing the filters.'
                                      : 'Orders placed from the POS appear here.',
                                ),
                              ),
                            ],
                          )
                        : NotificationListener<ScrollNotification>(
                            onNotification: (n) {
                              if (n.metrics.pixels >
                                  n.metrics.maxScrollExtent - 300) {
                                cubit.loadMore();
                              }
                              return false;
                            },
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.sm,
                                AppSpacing.lg,
                                96,
                              ),
                              itemCount:
                                  s.items.length + (s.loadingMore ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.md),
                              itemBuilder: (_, i) {
                                if (i >= s.items.length) {
                                  return const Padding(
                                    padding: EdgeInsets.all(AppSpacing.lg),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                      ),
                                    ),
                                  );
                                }
                                final o = s.items[i];
                                return OrderCard(
                                  order: o,
                                  currency: currency,
                                  onTap: () async {
                                    await context.push('/orders/${o.id}');
                                    if (context.mounted) {
                                      cubit.load(refresh: true);
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                  ),
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
      itemBuilder: (_, i) => Center(child: children[i]),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    showCheckmark: false,
    selectedColor: AppColors.brandSoft,
    labelStyle: TextStyle(
      color: selected ? AppColors.brandStrong : AppColors.inkSoft,
      fontWeight: FontWeight.w600,
    ),
    onSelected: (_) => onTap(),
  );
}
