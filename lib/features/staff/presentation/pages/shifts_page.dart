import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../domain/entities/shift.dart';
import '../../domain/entities/staff_member.dart';
import '../bloc/paged_cubit.dart';
import '../bloc/shifts_cubit.dart';
import '../utils/branch_time.dart';
import '../widgets/form_fields.dart';
import '../widgets/paged_list.dart';

/// Weekly shift list for the branch, or for one [staff] member.
class ShiftsPage extends StatelessWidget {
  const ShiftsPage({super.key, this.staff});
  final StaffMember? staff;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        sl<ShiftsCubit>(param1: selectedBranchId(context), param2: staff?.id)
          ..load(),
    child: _ShiftsView(staff: staff),
  );
}

class _ShiftsView extends StatelessWidget {
  const _ShiftsView({this.staff});
  final StaffMember? staff;

  Future<void> _go(BuildContext context, String path, {Object? extra}) async {
    final cubit = context.read<ShiftsCubit>();
    final changed = await context.push<bool>(path, extra: extra);
    if (changed == true) cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShiftsCubit>();
    final readOnly = isReadOnly(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          staff == null ? 'Shifts' : '${staff!.fullName} · shifts',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (staff == null) const BranchChip(),
          if (!readOnly)
            IconButton(
              tooltip: 'Add shifts in bulk',
              icon: const Icon(LucideIcons.calendarPlus),
              onPressed: () => _go(context, '/team/shifts/bulk'),
            ),
        ],
      ),
      floatingActionButton: readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _go(
                context,
                '/team/shifts/form',
                extra: ShiftFormArgs(staffId: staff?.id),
              ),
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Add shift'),
            ),
      body: Column(
        children: [
          BlocBuilder<ShiftsCubit, PagedState<Shift>>(
            builder: (context, _) {
              final f = DateFormat('d MMM');
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous week',
                      icon: const Icon(LucideIcons.chevronLeft),
                      onPressed: () => cubit.shiftWeek(-1),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: cubit.goToday,
                        child: Text(
                          '${f.format(cubit.weekStart)} – ${f.format(cubit.weekEnd)}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next week',
                      icon: const Icon(LucideIcons.chevronRight),
                      onPressed: () => cubit.shiftWeek(1),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: PagedListView<Shift>(
              cubit: cubit,
              emptyTitle: 'No shifts this week',
              emptyMessage: 'Tap “Add shift” to schedule your team.',
              emptyIcon: LucideIcons.calendarX,
              itemBuilder: (context, s, i, all) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (i == 0 || all[i - 1].date != s.date) _DayHeader(s.date),
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _ShiftTile(
                      shift: s,
                      readOnly: readOnly,
                      onEdit: () => _go(
                        context,
                        '/team/shifts/form',
                        extra: ShiftFormArgs(shift: s),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Route argument for the shift form.
class ShiftFormArgs {
  const ShiftFormArgs({this.shift, this.staffId});
  final Shift? shift;
  final String? staffId;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader(this.date);
  final String date;

  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse(date);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.md,
        bottom: AppSpacing.sm,
        left: AppSpacing.xs,
      ),
      child: Text(
        d == null ? date : DateFormat('EEEE, d MMM').format(d),
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: AppColors.inkSoft),
      ),
    );
  }
}

class _ShiftTile extends StatelessWidget {
  const _ShiftTile({
    required this.shift,
    required this.readOnly,
    required this.onEdit,
  });
  final Shift shift;
  final bool readOnly;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final range =
        '${BranchTime.hm12(shift.startTime)} – ${BranchTime.hm12(shift.endTime)}${shift.endsNextDay ? ' (+1)' : ''}';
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
            const Icon(LucideIcons.clock, color: AppColors.brand),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shift.staffName,
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    range,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      StatusPill(roleLabel(shift.staffRole)),
                      StatusPill(
                        BranchTime.duration(shift.scheduledMinutes),
                        tone: PillTone.info,
                      ),
                      if (shift.breakMinutes > 0)
                        StatusPill(
                          '${shift.breakMinutes}m break',
                          tone: PillTone.warning,
                        ),
                    ],
                  ),
                  if ((shift.note ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      shift.note!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            if (!readOnly)
              IconButton(
                tooltip: 'Delete shift',
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 20,
                  color: AppColors.danger,
                ),
                onPressed: () async {
                  final cubit = context.read<ShiftsCubit>();
                  final ok = await confirm(
                    context,
                    title: 'Delete shift?',
                    message: '${shift.staffName} on ${shift.date}, $range.',
                  );
                  if (!ok) return;
                  final err = await cubit.delete(shift.id);
                  if (context.mounted) {
                    showAppSnack(
                      context,
                      err ?? 'Shift deleted',
                      error: err != null,
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
