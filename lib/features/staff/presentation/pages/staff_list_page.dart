import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../domain/entities/staff_member.dart';
import '../bloc/paged_cubit.dart';
import '../bloc/staff_list_cubit.dart';
import '../widgets/form_fields.dart';
import '../widgets/paged_list.dart';

class StaffListPage extends StatelessWidget {
  const StaffListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<StaffListCubit>(param1: selectedBranchId(context))..load(),
      child: const _StaffView(),
    );
  }
}

class _StaffView extends StatefulWidget {
  const _StaffView();

  @override
  State<_StaffView> createState() => _StaffViewState();
}

class _StaffViewState extends State<_StaffView> {
  Timer? _debounce;

  static const _roles = <String?, String>{
    null: 'All',
    'MANAGER': 'Managers',
    'CASHIER': 'Cashiers',
    'WAITER': 'Waiters',
    'KITCHEN': 'Kitchen',
    'INVENTORY_MANAGER': 'Inventory',
    'WAREHOUSE_INCHARGE': 'Warehouse',
  };

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _openForm(BuildContext context, [StaffMember? staff]) async {
    final cubit = context.read<StaffListCubit>();
    final changed = await context.push<bool>('/staff/form', extra: staff);
    if (changed == true) cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StaffListCubit>();
    final readOnly = isReadOnly(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Staff'), actions: const [BranchChip()]),
      floatingActionButton: readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(context),
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.userPlus),
              label: const Text('Add staff'),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: NeuTextField(
              hint: 'Search name, email or phone',
              prefixIcon: LucideIcons.search,
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(
                  const Duration(milliseconds: 400),
                  () => cubit.setSearch(v),
                );
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: BlocBuilder<StaffListCubit, PagedState<StaffMember>>(
              buildWhen: (_, _) => true,
              builder: (context, _) => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: [
                  for (final e in _roles.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: cubit.role == e.key,
                        onSelected: (_) => cubit.setRole(e.key),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: PagedListView<StaffMember>(
              cubit: cubit,
              emptyTitle: 'No staff found',
              emptyMessage: 'Add your first team member or change the filters.',
              emptyIcon: LucideIcons.users,
              itemBuilder: (context, s, _, _) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _StaffTile(
                  staff: s,
                  readOnly: readOnly,
                  onEdit: () => _openForm(context, s),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StaffTile extends StatelessWidget {
  const _StaffTile({
    required this.staff,
    required this.readOnly,
    required this.onEdit,
  });
  final StaffMember staff;
  final bool readOnly;
  final VoidCallback onEdit;

  Future<void> _onMenu(BuildContext context, String v) async {
    final cubit = context.read<StaffListCubit>();
    switch (v) {
      case 'edit':
        onEdit();
      case 'shifts':
        context.push('/team/shifts', extra: staff);
      case 'attendance':
        context.push('/team/attendance', extra: staff);
      case 'resend':
        final (msg, err) = await cubit.resendLogin(staff.id);
        if (context.mounted) showAppSnack(context, msg, error: err);
      case 'delete':
        final ok = await confirm(
          context,
          title: 'Delete ${staff.fullName}?',
          message:
              'This also deletes their login. Consider marking them inactive to keep history.',
        );
        if (!ok) return;
        final err = await cubit.delete(staff.id);
        if (context.mounted) {
          showAppSnack(context, err ?? 'Staff deleted', error: err != null);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final initial = staff.fullName.isEmpty
        ? '?'
        : staff.fullName[0].toUpperCase();
    return InkWell(
      borderRadius: AppRadius.lgAll,
      onTap: readOnly ? null : onEdit,
      child: NeuContainer(
        depth: NeuDepth.raisedSm,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.brandSoft,
              foregroundColor: AppColors.brandStrong,
              child: Text(
                initial,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    staff.fullName,
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    staff.email,
                    style: Theme.of(context).textTheme.bodyMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      StatusPill(staff.role.label),
                      if (!staff.active)
                        const StatusPill('Inactive', tone: PillTone.warning),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Actions',
              icon: const Icon(
                LucideIcons.ellipsisVertical,
                color: AppColors.muted,
              ),
              onSelected: (v) => _onMenu(context, v),
              itemBuilder: (_) => [
                if (!readOnly)
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'shifts', child: Text('Shifts')),
                const PopupMenuItem(
                  value: 'attendance',
                  child: Text('Attendance'),
                ),
                if (!readOnly)
                  const PopupMenuItem(
                    value: 'resend',
                    child: Text('Resend login details'),
                  ),
                if (!readOnly)
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
