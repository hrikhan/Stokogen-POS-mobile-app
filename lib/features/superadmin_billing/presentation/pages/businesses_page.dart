import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business.dart';
import '../bloc/filters.dart';
import '../bloc/paged_cubit.dart';
import '../format.dart';
import '../widgets/common.dart';
import '../widgets/paged_list.dart';

typedef BusinessesCubit = PagedCubit<BusinessSummary, BusinessFilter>;

class BusinessesPage extends StatelessWidget {
  const BusinessesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider<BusinessesCubit>(
    create: (_) => sl<BusinessesCubit>()..load(),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  static const _statuses = <(String, String?)>[
    ('All', null),
    ('Active', 'active'),
    ('Grace', 'grace'),
    ('Expired', 'expired'),
    ('Suspended', 'suspended'),
    ('No plan', 'none'),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BusinessesCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Businesses')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        icon: const Icon(LucideIcons.plus),
        label: const Text('Register'),
        onPressed: () async {
          final created = await context.push<bool>('/sa/businesses/register');
          if (created == true) cubit.refresh();
        },
      ),
      body: BlocBuilder<BusinessesCubit, PagedState<BusinessSummary>>(
        buildWhen: (p, c) => p.total != c.total,
        builder: (context, s) => PagedListView<BusinessSummary, BusinessFilter>(
          emptyTitle: 'No businesses found',
          emptyMessage:
              'Try a different search or filter, or register a new business.',
          emptyIcon: LucideIcons.building2,
          header: Column(
            children: [
              SearchField(
                hint: 'Search name, email or phone',
                initial: cubit.filter.search,
                onChanged: (v) =>
                    cubit.setFilter(cubit.filter.copyWith(search: v)),
              ),
              FilterChips<String?>(
                options: _statuses,
                selected: cubit.filter.status,
                onSelected: (v) => cubit.setFilter(
                  v == null
                      ? cubit.filter.copyWith(clearStatus: true)
                      : cubit.filter.copyWith(status: v),
                ),
              ),
            ],
          ),
          itemBuilder: (context, b) =>
              _BusinessTile(b: b, onReturn: cubit.refresh),
        ),
      ),
    );
  }
}

class _BusinessTile extends StatelessWidget {
  const _BusinessTile({required this.b, required this.onReturn});
  final BusinessSummary b;
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () async {
      await context.push('/sa/businesses/${b.id}');
      onReturn();
    },
    child: NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  b.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              SubscriptionPill(b.subscriptionStatus, isTrial: b.isTrial),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            b.email,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(LucideIcons.layers, size: 14, color: AppColors.muted),
              const SizedBox(width: 4),
              Text(
                b.planName ?? 'No plan',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.inkSoft,
                ),
              ),
              const Spacer(),
              if (b.endDate != null)
                Text(
                  'Ends ${formatDate(b.endDate)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
