import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/staff_member.dart';
import '../bloc/attendance_cubit.dart';
import '../bloc/paged_cubit.dart';
import '../utils/branch_time.dart';
import '../widgets/form_fields.dart';
import '../widgets/paged_list.dart';

/// Attendance management: records list + per-staff summary.
class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key, this.staff});
  final StaffMember? staff;

  @override
  Widget build(BuildContext context) {
    final branch = selectedBranchId(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              sl<AttendanceCubit>(param1: branch, param2: staff?.id)..load(),
        ),
        BlocProvider(
          create: (_) => sl<AttendanceSummaryCubit>(param1: branch)..load(),
        ),
      ],
      child: _AttendanceView(staff: staff),
    );
  }
}

class _AttendanceView extends StatelessWidget {
  const _AttendanceView({this.staff});
  final StaffMember? staff;

  @override
  Widget build(BuildContext context) {
    final readOnly = isReadOnly(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            staff == null ? 'Attendance' : '${staff!.fullName} · attendance',
            overflow: TextOverflow.ellipsis,
          ),
          actions: [if (staff == null) const BranchChip()],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Records'),
              Tab(text: 'Summary'),
            ],
            labelColor: AppColors.brandStrong,
            indicatorColor: AppColors.brand,
          ),
        ),
        floatingActionButton: readOnly
            ? null
            : FloatingActionButton.extended(
                onPressed: () async {
                  final cubit = context.read<AttendanceCubit>();
                  final changed = await context.push<bool>(
                    '/team/attendance/form',
                    extra: AttendanceFormArgs(staffId: staff?.id),
                  );
                  if (changed == true) cubit.refresh();
                },
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.white,
                icon: const Icon(LucideIcons.plus),
                label: const Text('Manual entry'),
              ),
        body: TabBarView(
          children: [
            _RecordsTab(readOnly: readOnly),
            const _SummaryTab(),
          ],
        ),
      ),
    );
  }
}

/// Route argument for the attendance form.
class AttendanceFormArgs {
  const AttendanceFormArgs({this.record, this.staffId});
  final AttendanceRecord? record;
  final String? staffId;
}

Future<DateTimeRange?> _pickRange(
  BuildContext context,
  DateTime from,
  DateTime to,
) => showDateRangePicker(
  context: context,
  firstDate: DateTime(2020),
  lastDate: DateTime.now().add(const Duration(days: 1)),
  initialDateRange: DateTimeRange(start: from, end: to),
);

String _rangeLabel(DateTime a, DateTime b) {
  final f = DateFormat('d MMM');
  return '${f.format(a)} – ${f.format(b)}';
}

class _RecordsTab extends StatelessWidget {
  const _RecordsTab({required this.readOnly});
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AttendanceCubit>();
    final zone = branchZone(context);
    return Column(
      children: [
        BlocBuilder<AttendanceCubit, PagedState<AttendanceRecord>>(
          builder: (context, _) => Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(LucideIcons.calendarRange, size: 16),
                  label: Text(
                    cubit.openOnly
                        ? 'All dates'
                        : _rangeLabel(cubit.from, cubit.to),
                  ),
                  onPressed: cubit.openOnly
                      ? null
                      : () async {
                          final r = await _pickRange(
                            context,
                            cubit.from,
                            cubit.to,
                          );
                          if (r != null) cubit.setRange(r.start, r.end);
                        },
                ),
                const SizedBox(width: AppSpacing.sm),
                FilterChip(
                  label: const Text('On duty now'),
                  selected: cubit.openOnly,
                  onSelected: cubit.setOpenOnly,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: PagedListView<AttendanceRecord>(
            cubit: cubit,
            emptyTitle: 'No attendance records',
            emptyMessage: 'Nothing recorded for this period.',
            emptyIcon: LucideIcons.clipboardCheck,
            itemBuilder: (context, r, _, _) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _RecordTile(record: r, zone: zone, readOnly: readOnly),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({
    required this.record,
    required this.zone,
    required this.readOnly,
  });
  final AttendanceRecord record;
  final String zone;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final cubit = context.read<AttendanceCubit>();
    final out = r.clockOut == null
        ? 'On duty'
        : BranchTime.time(r.clockOut!, zone);
    return InkWell(
      borderRadius: AppRadius.lgAll,
      onTap: readOnly
          ? null
          : () async {
              final changed = await context.push<bool>(
                '/team/attendance/form',
                extra: AttendanceFormArgs(record: r),
              );
              if (changed == true) cubit.refresh();
            },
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
            Icon(
              r.isOpen ? LucideIcons.circleDot : LucideIcons.circleCheck,
              color: r.isOpen ? AppColors.success : AppColors.brand,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.staffName,
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${BranchTime.dateTime(r.clockIn, zone)}  →  $out',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (r.isOpen)
                        const StatusPill('On duty', tone: PillTone.success)
                      else
                        StatusPill(
                          BranchTime.duration(r.workedMinutes),
                          tone: PillTone.info,
                        ),
                      if (r.lateMinutes > 0)
                        StatusPill(
                          'Late ${r.lateMinutes}m',
                          tone: PillTone.warning,
                        ),
                      if (r.leftEarlyMinutes > 0)
                        StatusPill(
                          'Left early ${r.leftEarlyMinutes}m',
                          tone: PillTone.warning,
                        ),
                      if (r.source == 'MANUAL') const StatusPill('Manual'),
                    ],
                  ),
                  if ((r.note ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      r.note!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            if (!readOnly)
              IconButton(
                tooltip: 'Delete record',
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 20,
                  color: AppColors.danger,
                ),
                onPressed: () async {
                  final ok = await confirm(
                    context,
                    title: 'Delete record?',
                    message:
                        '${r.staffName}, ${BranchTime.dateTime(r.clockIn, zone)}.',
                  );
                  if (!ok) return;
                  final err = await cubit.delete(r.id);
                  if (context.mounted) {
                    showAppSnack(
                      context,
                      err ?? 'Record deleted',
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

class _SummaryTab extends StatelessWidget {
  const _SummaryTab();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AttendanceSummaryCubit>();
    return BlocBuilder<AttendanceSummaryCubit, SummaryState>(
      builder: (context, s) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                avatar: const Icon(LucideIcons.calendarRange, size: 16),
                label: Text(_rangeLabel(cubit.from, cubit.to)),
                onPressed: () async {
                  final r = await _pickRange(context, cubit.from, cubit.to);
                  if (r != null) cubit.setRange(r.start, r.end);
                },
              ),
            ),
          ),
          Expanded(
            child: s.loading
                ? const SkeletonList()
                : s.error != null
                ? ErrorState(message: s.error!, onRetry: cubit.load)
                : s.rows.isEmpty
                ? const EmptyState(
                    title: 'No data for this period',
                    icon: LucideIcons.chartColumn,
                  )
                : RefreshIndicator(
                    onRefresh: cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        96,
                      ),
                      itemCount: s.rows.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (_, i) => _SummaryCard(row: s.rows[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.row});
  final AttendanceSummaryRow row;

  @override
  Widget build(BuildContext context) {
    Widget stat(String label, String value, {Color? color}) => Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
    return NeuContainer(
      depth: NeuDepth.raisedSm,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.staffName,
                  style: Theme.of(context).textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (row.onDuty)
                const StatusPill('On duty', tone: PillTone.success),
            ],
          ),
          Text(
            roleLabel(row.staffRole),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              stat('Worked', BranchTime.duration(row.workedMinutes)),
              stat('Scheduled', BranchTime.duration(row.scheduledMinutes)),
              stat('Attended', '${row.attendedShifts}/${row.scheduledShifts}'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              stat(
                'Absent',
                '${row.absentShifts}',
                color: row.absentShifts > 0 ? AppColors.dangerDark : null,
              ),
              stat(
                'Late',
                '${row.lateCount} · ${row.lateMinutes}m',
                color: row.lateCount > 0 ? AppColors.warningDark : null,
              ),
              stat('Left early', '${row.leftEarlyCount}'),
            ],
          ),
        ],
      ),
    );
  }
}
