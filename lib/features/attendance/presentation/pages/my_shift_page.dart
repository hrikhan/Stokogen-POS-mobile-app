import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/attendance_entities.dart';
import '../cubit/attendance_cubits.dart';
import '../cubit/paged_cubit.dart';

String fmtMinutes(int m) {
  if (m <= 0) return '0m';
  final h = m ~/ 60;
  final r = m % 60;
  return h == 0 ? '${r}m' : '${h}h ${r.toString().padLeft(2, '0')}m';
}

String fmtClock(String hhmmss) =>
    hhmmss.length >= 5 ? hhmmss.substring(0, 5) : hhmmss;

/// Bottom-nav root for [AppDestination.myShift]. Works for every staff role.
class MyShiftPage extends StatelessWidget {
  const MyShiftPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<MyShiftCubit>()..load()),
        BlocProvider(create: (_) => sl<MyShiftsCubit>()..load()),
        BlocProvider(create: (_) => sl<AttendanceHistoryCubit>()..load()),
      ],
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('My shift'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Today'),
                Tab(text: 'Shifts'),
                Tab(text: 'History'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [_TodayTab(), _ShiftsTab(), _HistoryTab()],
          ),
        ),
      ),
    );
  }
}

// ---------------- Today ----------------

class _TodayTab extends StatelessWidget {
  const _TodayTab();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MyShiftCubit, MyShiftState>(
      listenWhen: (p, c) => c.message != null && p.message != c.message,
      listener: (context, s) {
        showAppSnack(context, s.message!, error: s.messageIsError);
        context.read<MyShiftCubit>().messageShown();
        if (!s.messageIsError) {
          context.read<AttendanceHistoryCubit>().refresh();
        }
      },
      builder: (context, s) {
        if (s.status == MyShiftStatus.loading) {
          return const SkeletonList(count: 3, itemHeight: 120);
        }
        if (s.status == MyShiftStatus.error) {
          return ErrorState(
            message: s.error ?? 'Could not load your shift.',
            onRetry: () => context.read<MyShiftCubit>().load(),
          );
        }
        final c = s.current!;
        return RefreshIndicator(
          onRefresh: () => context.read<MyShiftCubit>().load(silent: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              _DutyCard(current: c, updating: s.updating),
              const SizedBox(height: AppSpacing.lg),
              if (c.shift != null)
                _ShiftCard(
                  shift: c.shift!,
                  title: c.onDuty ? 'Current shift' : 'Next shift',
                ),
              if (c.shift == null)
                const NeuContainer(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Text('No shift scheduled. You can still clock in.'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DutyCard extends StatelessWidget {
  const _DutyCard({required this.current, required this.updating});
  final CurrentAttendance current;
  final bool updating;

  @override
  Widget build(BuildContext context) {
    final on = current.onDuty;
    final a = current.attendance;
    return NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                on ? LucideIcons.circleCheck : LucideIcons.circlePause,
                color: on ? AppColors.success : AppColors.muted,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  on ? 'You are on duty' : 'You are off duty',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              StatusPill(
                on ? 'On duty' : 'Off duty',
                tone: on ? PillTone.success : PillTone.neutral,
              ),
            ],
          ),
          if (on && a != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _Stat(
              label: 'Clocked in',
              value: DateFormat('EEE d MMM, HH:mm').format(a.clockIn),
            ),
            _Stat(
              label: 'Late',
              value: fmtMinutes(a.lateMinutes),
              warn: a.lateMinutes > 0,
            ),
            if (a.note != null && a.note!.isNotEmpty)
              _Stat(label: 'Note', value: a.note!),
          ],
          const SizedBox(height: AppSpacing.xl),
          NeuButton(
            label: on ? 'Clock out' : 'Clock in',
            icon: on ? LucideIcons.logOut : LucideIcons.logIn,
            loading: updating,
            onPressed: () => _ask(context, on),
          ),
        ],
      ),
    );
  }

  Future<void> _ask(BuildContext context, bool clockOut) async {
    final cubit = context.read<MyShiftCubit>();
    final ctrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          MediaQuery.of(c).viewInsets.bottom + AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              clockOut ? 'Clock out' : 'Clock in',
              style: Theme.of(c).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: ctrl,
              label: 'Note (optional)',
              hint: clockOut ? 'e.g. Left on time' : 'e.g. Bus was late',
              prefixIcon: LucideIcons.messageSquare,
            ),
            const SizedBox(height: AppSpacing.xl),
            NeuButton(
              label: 'Confirm',
              onPressed: () => Navigator.pop(c, true),
            ),
          ],
        ),
      ),
    );
    final note = ctrl.text;
    ctrl.dispose();
    if (ok == true) {
      clockOut
          ? await cubit.clockOut(note: note)
          : await cubit.clockIn(note: note);
    }
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.warn = false});
  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: warn ? AppColors.warningDark : AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.shift, this.title});
  final Shift shift;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(shift.date);
    return NeuContainer(
      depth: NeuDepth.raisedSm,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Text(
              title!,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: AppColors.muted),
            ),
          if (title != null) const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                LucideIcons.calendarDays,
                size: 18,
                color: AppColors.brand,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                date == null
                    ? shift.date
                    : DateFormat('EEE, d MMM').format(date),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                '${fmtClock(shift.startTime)} – ${fmtClock(shift.endTime)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${fmtMinutes(shift.scheduledMinutes)} scheduled · ${shift.breakMinutes}m break',
          ),
          if (shift.note != null && shift.note!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(shift.note!, style: const TextStyle(color: AppColors.inkSoft)),
          ],
        ],
      ),
    );
  }
}

// ---------------- Shifts ----------------

class _ShiftsTab extends StatelessWidget {
  const _ShiftsTab();

  @override
  Widget build(BuildContext context) {
    return _PagedList<Shift, MyShiftsCubit>(
      emptyTitle: 'No shifts',
      emptyMessage: 'You have no shifts in the past week or next two weeks.',
      itemBuilder: (s) => _ShiftCard(shift: s),
    );
  }
}

// ---------------- History ----------------

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    return _PagedList<AttendanceRecord, AttendanceHistoryCubit>(
      emptyTitle: 'No attendance yet',
      emptyMessage: 'Your clock in/out records will show here.',
      itemBuilder: (r) => _RecordCard(record: r),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record});
  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final f = DateFormat('HH:mm');
    return NeuContainer(
      depth: NeuDepth.raisedSm,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                DateFormat('EEE, d MMM').format(r.clockIn),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              StatusPill(
                r.isOpen ? 'On duty' : 'Done',
                tone: r.isOpen ? PillTone.success : PillTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${f.format(r.clockIn)} – ${r.clockOut == null ? 'now' : f.format(r.clockOut!)}  ·  worked ${fmtMinutes(r.workedMinutes)}',
          ),
          if (r.lateMinutes > 0 || r.leftEarlyMinutes > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                if (r.lateMinutes > 0)
                  StatusPill(
                    'Late ${fmtMinutes(r.lateMinutes)}',
                    tone: PillTone.warning,
                  ),
                if (r.leftEarlyMinutes > 0)
                  StatusPill(
                    'Left early ${fmtMinutes(r.leftEarlyMinutes)}',
                    tone: PillTone.warning,
                  ),
              ],
            ),
          ],
          if (r.note != null && r.note!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(r.note!, style: const TextStyle(color: AppColors.inkSoft)),
          ],
        ],
      ),
    );
  }
}

class _PagedList<T, C extends PagedCubit<T>> extends StatelessWidget {
  const _PagedList({
    required this.itemBuilder,
    required this.emptyTitle,
    required this.emptyMessage,
  });
  final Widget Function(T) itemBuilder;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<C, PagedState<T>>(
      builder: (context, s) {
        switch (s.status) {
          case PagedStatus.loading:
            return const SkeletonList(count: 5, itemHeight: 96);
          case PagedStatus.error:
            return ErrorState(
              message: s.error ?? 'Could not load.',
              onRetry: () => context.read<C>().load(),
            );
          case PagedStatus.empty:
            return RefreshIndicator(
              onRefresh: () => context.read<C>().refresh(),
              child: LayoutBuilder(
                builder: (_, c) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: c.maxHeight,
                    child: EmptyState(
                      title: emptyTitle,
                      message: emptyMessage,
                      icon: LucideIcons.calendarX,
                    ),
                  ),
                ),
              ),
            );
          case PagedStatus.success:
            return RefreshIndicator(
              onRefresh: () => context.read<C>().refresh(),
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.pixels > n.metrics.maxScrollExtent - 240) {
                    context.read<C>().loadMore();
                  }
                  return false;
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: s.items.length + (s.loadingMore ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (_, i) => i >= s.items.length
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.md),
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                        )
                      : itemBuilder(s.items[i]),
                ),
              ),
            );
        }
      },
    );
  }
}
