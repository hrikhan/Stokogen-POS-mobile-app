import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/customer_entities.dart';
import '../customer_access.dart';
import '../customers_cubit.dart';

class CustomersPage extends StatelessWidget {
  const CustomersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branch = context.watch<BranchCubit>().state.selected;
    if (branch == null) return const Scaffold(body: SkeletonList());
    return BlocProvider(
      key: ValueKey(branch.id),
      create: (_) => sl<CustomersCubit>(param1: branch.id)..load(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final canManage = canManageCustomers(
      context.select((AuthBloc b) => b.state.user),
    );

    return BlocConsumer<CustomersCubit, CustomersState>(
      listenWhen: (p, c) => c.toast != null && p.toast != c.toast,
      listener: (c, s) => showAppSnack(c, s.toast!, error: true),
      builder: (context, s) {
        final cubit = context.read<CustomersCubit>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Customers'),
            actions: const [BranchChip()],
          ),
          floatingActionButton: canManage
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.white,
                  icon: const Icon(LucideIcons.userPlus),
                  label: const Text('New customer'),
                  onPressed: () async {
                    final c = await context.push<Customer>('/customers/form');
                    if (c != null) cubit.load(refresh: true);
                  },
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
                  hint: 'Search name, phone or email',
                  prefixIcon: LucideIcons.search,
                  onChanged: cubit.onQueryChanged,
                ),
              ),
              Expanded(
                child: switch (s.status) {
                  CustomersStatus.loading => const SkeletonList(itemHeight: 72),
                  CustomersStatus.error => ErrorState(
                    message: s.error ?? '',
                    onRetry: cubit.load,
                  ),
                  CustomersStatus.ready => RefreshIndicator(
                    onRefresh: () => cubit.load(refresh: true),
                    child: s.items.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: 360,
                                child: EmptyState(
                                  icon: LucideIcons.users,
                                  title: s.query.isEmpty
                                      ? 'No customers yet'
                                      : 'No matches',
                                  message: s.query.isEmpty && canManage
                                      ? 'Add customers to track orders and loyalty points.'
                                      : null,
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
                                return _CustomerTile(
                                  customer: s.items[i],
                                  onTap: () async {
                                    await context.push(
                                      '/customers/${s.items[i].id}',
                                    );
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

class _CustomerTile extends StatelessWidget {
  const _CustomerTile({required this.customer, required this.onTap});
  final Customer customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: AppRadius.lgAll,
    onTap: onTap,
    child: NeuContainer(
      depth: NeuDepth.raisedSm,
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.brandSoft,
            child: Text(
              customer.initials,
              style: const TextStyle(
                color: AppColors.brandStrong,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  [customer.phone, customer.email]
                      .where((e) => e.isNotEmpty)
                      .join(' · ')
                      .ifEmpty('No contact info'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          if (customer.loyaltyPoints > 0)
            StatusPill(
              '${customer.loyaltyPoints} pts',
              tone: PillTone.warning,
              icon: LucideIcons.star,
            ),
        ],
      ),
    ),
  );
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
