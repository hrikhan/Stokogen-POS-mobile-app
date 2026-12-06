import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../../shared/widgets/branch_chip.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/reservation_entities.dart';
import '../reservation_access.dart';
import '../reservations_cubit.dart';

/// Reservations list: day strip, search, status filters, grouped by time.
class ReservationsPage extends StatelessWidget {
  const ReservationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final branch = context.watch<BranchCubit>().state.selected;
    if (branch == null) return const Scaffold(body: SkeletonList());
    return BlocProvider(
      key: ValueKey(branch.id),
      create: (_) => sl<ReservationsCubit>(param1: branch.id)..load(),
      child: _ReservationsView(branchId: branch.id),
    );
  }
}

class _ReservationsView extends StatelessWidget {
  const _ReservationsView({required this.branchId});
  final String branchId;

  Future<void> _openForm(BuildContext context, {Reservation? edit}) async {
    final cubit = context.read<ReservationsCubit>();
    final saved = await context.push<bool>(
      '/reservations/form',
      extra: ReservationFormArgs(
        branchId: branchId,
        date: cubit.state.date,
        reservation: edit,
      ),
    );
    if (saved == true) cubit.refresh(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    final manage = canManageReservations(user);

    return BlocConsumer<ReservationsCubit, ReservationsState>(
      listenWhen: (p, c) => c.toast != null && p.toast != c.toast,
      listener: (c, s) => showAppSnack(c, s.toast!, error: s.toastIsError),
      builder: (context, s) {
        final cubit = context.read<ReservationsCubit>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Reservations'),
            actions: const [BranchChip()],
          ),
          floatingActionButton: manage
              ? FloatingActionButton.extended(
                  onPressed: () => _openForm(context),
                  icon: const Icon(LucideIcons.plus),
                  label: const Text('New'),
                )
              : null,
          body: Column(
            children: [
              _DayStrip(selected: s.date, onPick: cubit.setDate),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: NeuTextField(
                  hint: 'Search name, phone or table',
                  prefixIcon: LucideIcons.search,
                  onChanged: cubit.setSearch,
                ),
              ),
              _FilterRow(state: s, onPick: cubit.setFilter),
              Expanded(
                child: _Body(
                  state: s,
                  manage: manage,
                  onEdit: (r) => _openForm(context, edit: r),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.selected, required this.onPick});
  final DateTime selected;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // 2 days back, 28 ahead, plus the selected day if outside that range.
    final days = [for (var i = -2; i < 28; i++) today.add(Duration(days: i))];
    if (!days.contains(selected)) days.insert(0, selected);

    return SizedBox(
      height: 84,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Pick a date',
            icon: const Icon(LucideIcons.calendarDays, color: AppColors.brand),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: selected,
                firstDate: today.subtract(const Duration(days: 365)),
                lastDate: today.add(const Duration(days: 365)),
              );
              if (d != null) onPick(d);
            },
          ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.sm,
                horizontal: 4,
              ),
              itemCount: days.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, i) {
                final d = days[i];
                final sel = d == selected;
                return GestureDetector(
                  onTap: () => onPick(d),
                  child: SizedBox(
                    width: 56,
                    child: NeuContainer(
                      depth: sel ? NeuDepth.inset : NeuDepth.raisedSm,
                      radius: AppRadius.md,
                      borderColor: sel ? AppColors.brand : null,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            d == today ? 'Today' : DateFormat('EEE').format(d),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: sel
                                  ? AppColors.brandStrong
                                  : AppColors.muted,
                            ),
                          ),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: sel
                                  ? AppColors.brandStrong
                                  : AppColors.ink,
                            ),
                          ),
                          Text(
                            DateFormat('MMM').format(d),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.state, required this.onPick});
  final ReservationsState state;
  final ValueChanged<ReservationStatus?> onPick;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, ReservationStatus? s) {
      final sel = state.filter == s;
      return Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: ChoiceChip(
          label: Text('$label · ${state.count(s)}'),
          selected: sel,
          onSelected: (_) => onPick(s),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: [
          chip('All', null),
          for (final s in ReservationStatus.values) chip(s.label, s),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.state,
    required this.manage,
    required this.onEdit,
  });
  final ReservationsState state;
  final bool manage;
  final ValueChanged<Reservation> onEdit;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReservationsCubit>();
    switch (state.status) {
      case ReservationsStatus.loading:
        return const SkeletonList(itemHeight: 110);
      case ReservationsStatus.error:
        return ErrorState(
          message: state.error ?? 'Could not load.',
          onRetry: cubit.load,
        );
      case ReservationsStatus.ready:
        final list = state.visible;
        return RefreshIndicator(
          onRefresh: cubit.refresh,
          child: list.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: 320,
                      child: EmptyState(
                        icon: LucideIcons.calendarX,
                        title: state.items.isEmpty
                            ? 'No reservations'
                            : 'Nothing matches',
                        message: state.items.isEmpty
                            ? 'No bookings for ${DateFormat.yMMMEd().format(state.date)}.'
                            : 'Try another filter or search.',
                      ),
                    ),
                  ],
                )
              : _Grouped(list: list, manage: manage, onEdit: onEdit),
        );
    }
  }
}

class _Grouped extends StatelessWidget {
  const _Grouped({
    required this.list,
    required this.manage,
    required this.onEdit,
  });
  final List<Reservation> list;
  final bool manage;
  final ValueChanged<Reservation> onEdit;

  @override
  Widget build(BuildContext context) {
    final rows = <Object>[];
    String? last;
    for (final r in list) {
      final hour = r.time.length >= 2 ? r.time.substring(0, 2) : '00';
      if (hour != last) {
        rows.add('$hour:00');
        last = hour;
      }
      rows.add(r);
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        96,
      ),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row is String) {
          return Text(
            row,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: AppColors.muted),
          );
        }
        final r = row as Reservation;
        return ReservationCard(
          reservation: r,
          manage: manage,
          onEdit: () => onEdit(r),
        );
      },
    );
  }
}

class ReservationCard extends StatelessWidget {
  const ReservationCard({
    super.key,
    required this.reservation,
    required this.manage,
    required this.onEdit,
  });
  final Reservation reservation;
  final bool manage;
  final VoidCallback onEdit;

  static PillTone toneOf(ReservationStatus s) => switch (s) {
    ReservationStatus.pending => PillTone.warning,
    ReservationStatus.confirmed => PillTone.info,
    ReservationStatus.completed => PillTone.success,
    ReservationStatus.cancelled || ReservationStatus.noShow => PillTone.danger,
  };

  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final busy = context.select(
      (ReservationsCubit c) => c.state.busyIds.contains(r.id),
    );
    final cubit = context.read<ReservationsCubit>();

    return NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${r.shortTime} – ${r.endTime}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusPill(r.status.label, tone: toneOf(r.status)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(LucideIcons.user, size: 16, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  r.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if ((r.customerPhone ?? '').isNotEmpty)
                Text(
                  r.customerPhone!,
                  style: const TextStyle(
                    color: AppColors.inkSoft,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: 4,
            children: [
              _Meta(LucideIcons.users, '${r.guests} guests'),
              _Meta(
                LucideIcons.armchair,
                r.tables.isEmpty
                    ? 'No table yet'
                    : r.tables.map((t) => t.number).join(', '),
              ),
              _Meta(LucideIcons.phone, r.source.label),
            ],
          ),
          if (r.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              r.note,
              style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
            ),
          ],
          if (manage && r.status.isActive) ...[
            const SizedBox(height: AppSpacing.md),
            if (busy)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (r.status == ReservationStatus.pending)
                    _ActionBtn(
                      'Confirm',
                      LucideIcons.check,
                      () => cubit.confirm(r),
                    ),
                  _ActionBtn(
                    'Seat',
                    LucideIcons.armchair,
                    () => _seat(context, r),
                    primary: true,
                  ),
                  _ActionBtn('Edit', LucideIcons.pencil, onEdit),
                  _ActionBtn(
                    'No-show',
                    LucideIcons.userX,
                    () => _confirm(
                      context,
                      'Mark as no-show?',
                      'The tables will be freed.',
                      () => cubit.noShow(r),
                    ),
                  ),
                  _ActionBtn(
                    'Cancel',
                    LucideIcons.x,
                    () => _confirm(
                      context,
                      'Cancel reservation?',
                      '${r.displayName} · ${r.shortTime}',
                      () => cubit.cancel(r),
                    ),
                    danger: true,
                  ),
                ],
              ),
          ],
          if (manage &&
              !r.status.isActive &&
              r.status != ReservationStatus.completed) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: busy
                    ? null
                    : () => _confirm(
                        context,
                        'Delete reservation?',
                        'This cannot be undone.',
                        () => cubit.remove(r),
                      ),
                icon: const Icon(LucideIcons.trash2, size: 16),
                label: const Text('Delete'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Seating creates the order (POST /api/orders/ with `reservation_id`), so
  /// hand over to the POS with the reservation and its first table preselected.
  void _seat(BuildContext context, Reservation r) {
    final q = <String, String>{
      'reservationId': r.id,
      if (r.tables.isNotEmpty) 'tableId': r.tables.first.id,
    };
    context.push(Uri(path: '/pos', queryParameters: q).toString());
  }

  Future<void> _confirm(
    BuildContext context,
    String title,
    String body,
    VoidCallback onYes,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (ok == true) onYes();
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppColors.muted),
      const SizedBox(width: 4),
      Text(
        text,
        style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
      ),
    ],
  );
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn(
    this.label,
    this.icon,
    this.onTap, {
    this.primary = false,
    this.danger = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? AppColors.danger
        : (primary ? Colors.white : AppColors.brandStrong);
    return Material(
      color: primary
          ? AppColors.brand
          : (danger ? AppColors.dangerSoft : AppColors.brandSoft),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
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

/// Route payload for the form page.
class ReservationFormArgs {
  const ReservationFormArgs({
    required this.branchId,
    required this.date,
    this.reservation,
  });
  final String branchId;
  final DateTime date;
  final Reservation? reservation;
}
