import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/reservation_entities.dart';
import '../reservation_form_cubit.dart';
import '../reservations_cubit.dart' show apiDate;
import 'customer_picker_sheet.dart';
import 'reservations_page.dart' show ReservationFormArgs;

class ReservationFormPage extends StatelessWidget {
  const ReservationFormPage({super.key, required this.args});
  final ReservationFormArgs args;

  @override
  Widget build(BuildContext context) {
    final r = args.reservation;
    final initial = r == null
        ? ReservationDraft(
            date: apiDate(args.date),
            time: _defaultTime(args.date),
            guests: 2,
          )
        : ReservationDraft(
            date: r.date,
            time: r.time.length >= 5 ? r.time.substring(0, 5) : r.time,
            guests: r.guests,
            durationMinutes: r.durationMinutes,
            status: r.status,
            source: r.source,
            customerId: r.customerId,
            guestName: r.customerId == null ? (r.customerName ?? '') : '',
            guestPhone: r.customerId == null ? (r.customerPhone ?? '') : '',
            tableIds: [for (final t in r.tables) t.id],
            note: r.note,
          );
    return BlocProvider(
      create: (_) =>
          sl<ReservationFormCubit>(param1: args, param2: initial)..init(),
      child: _FormView(editing: r),
    );
  }

  /// Next half hour for today, otherwise 19:00.
  static String _defaultTime(DateTime d) {
    final now = DateTime.now();
    final isToday =
        d.year == now.year && d.month == now.month && d.day == now.day;
    if (!isToday) return '19:00';
    final mins = ((now.hour * 60 + now.minute) ~/ 30 + 1) * 30;
    final m = mins % (24 * 60);
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }
}

class _FormView extends StatefulWidget {
  const _FormView({this.editing});
  final Reservation? editing;

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  late final TextEditingController _guestName;
  late final TextEditingController _guestPhone;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final d = context.read<ReservationFormCubit>().state.draft;
    _guestName = TextEditingController(text: d.guestName);
    _guestPhone = TextEditingController(text: d.guestPhone);
    _note = TextEditingController(text: d.note);
  }

  @override
  void dispose() {
    _guestName.dispose();
    _guestPhone.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReservationFormCubit>();
    return BlocConsumer<ReservationFormCubit, ReservationFormState>(
      listenWhen: (p, c) =>
          (c.saved != null && p.saved != c.saved) ||
          (c.error != null && p.error != c.error),
      listener: (context, s) {
        if (s.saved != null) {
          showAppSnack(
            context,
            cubit.isEdit ? 'Reservation updated' : 'Reservation created',
          );
          context.pop(true);
        } else if (s.error != null) {
          showAppSnack(context, s.error!, error: true);
        }
      },
      builder: (context, s) {
        final d = s.draft;
        final isCustomer = d.customerId != null;
        return Scaffold(
          appBar: AppBar(
            title: Text(cubit.isEdit ? 'Edit reservation' : 'New reservation'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              const _SectionLabel('Guest'),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    label: Text('Customer'),
                    icon: Icon(LucideIcons.userCheck, size: 16),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text('Guest'),
                    icon: Icon(LucideIcons.user, size: 16),
                  ),
                ],
                selected: {isCustomer || s.customerLabel != null},
                onSelectionChanged: (v) async {
                  if (!v.first) {
                    cubit.useGuest();
                  } else {
                    await _pick(context, cubit);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              if (isCustomer)
                NeuContainer(
                  depth: NeuDepth.raisedSm,
                  radius: AppRadius.md,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.circleUser,
                        color: AppColors.brand,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(s.customerLabel ?? 'Selected customer'),
                      ),
                      TextButton(
                        onPressed: () => _pick(context, cubit),
                        child: const Text('Change'),
                      ),
                    ],
                  ),
                )
              else ...[
                NeuTextField(
                  controller: _guestName,
                  label: 'Guest name',
                  prefixIcon: LucideIcons.user,
                  onChanged: cubit.setGuestName,
                ),
                const SizedBox(height: AppSpacing.md),
                NeuTextField(
                  controller: _guestPhone,
                  label: 'Phone',
                  prefixIcon: LucideIcons.phone,
                  keyboardType: TextInputType.phone,
                  onChanged: cubit.setGuestPhone,
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              const _SectionLabel('When'),
              Row(
                children: [
                  Expanded(
                    child: _PickTile(
                      icon: LucideIcons.calendar,
                      label: DateFormat.yMMMEd().format(DateTime.parse(d.date)),
                      onTap: () async {
                        final now = DateTime.now();
                        final p = await showDatePicker(
                          context: context,
                          initialDate: DateTime.parse(d.date),
                          firstDate: DateTime(now.year, now.month, now.day - 1),
                          lastDate: now.add(const Duration(days: 365)),
                        );
                        if (p != null) cubit.setDate(apiDate(p));
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _PickTile(
                      icon: LucideIcons.clock,
                      label: d.time,
                      onTap: () async {
                        final parts = d.time.split(':');
                        final p = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: int.tryParse(parts[0]) ?? 19,
                            minute: int.tryParse(parts[1]) ?? 0,
                          ),
                        );
                        if (p != null) {
                          cubit.setTime(
                            '${p.hour.toString().padLeft(2, '0')}:${p.minute.toString().padLeft(2, '0')}',
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _Stepper(
                      label: 'Guests',
                      value: d.guests,
                      onChanged: cubit.setGuests,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _Stepper(
                      label: 'Minutes',
                      value: d.durationMinutes,
                      step: 15,
                      onChanged: cubit.setDuration,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              const _SectionLabel('Tables'),
              _TablePicker(
                state: s,
                onToggle: cubit.toggleTable,
                onRetry: cubit.init,
              ),
              const SizedBox(height: AppSpacing.xl),
              const _SectionLabel('Status'),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final st in const [
                    ReservationStatus.pending,
                    ReservationStatus.confirmed,
                  ])
                    ChoiceChip(
                      label: Text(st.label),
                      selected: d.status == st,
                      onSelected: (_) => cubit.setStatus(st),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel('Source'),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final so in ReservationSource.values)
                    ChoiceChip(
                      label: Text(so.label),
                      selected: d.source == so,
                      onSelected: (_) => cubit.setSource(so),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: _note,
                label: 'Note (optional)',
                prefixIcon: LucideIcons.stickyNote,
                onChanged: cubit.setNote,
              ),
              const SizedBox(height: AppSpacing.xl),
              NeuButton(
                label: cubit.isEdit ? 'Save changes' : 'Create reservation',
                icon: LucideIcons.check,
                loading: s.saving,
                onPressed: cubit.submit,
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pick(BuildContext context, ReservationFormCubit cubit) async {
    final c = await pickCustomer(context, cubit.branchId);
    if (c != null) {
      cubit.setCustomer(
        c.id,
        c.phone.isEmpty ? c.fullName : '${c.fullName} · ${c.phone}',
      );
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _PickTile extends StatelessWidget {
  const _PickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: AppRadius.mdAll,
    onTap: onTap,
    child: NeuContainer(
      depth: NeuDepth.inset,
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.brand),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onChanged,
    this.step = 1,
  });
  final String label;
  final int value;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => NeuContainer(
    depth: NeuDepth.raisedSm,
    radius: AppRadius.md,
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Less $label',
          onPressed: () => onChanged(value - step),
          icon: const Icon(LucideIcons.minus, size: 18),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'More $label',
          onPressed: () => onChanged(value + step),
          icon: const Icon(LucideIcons.plus, size: 18),
        ),
      ],
    ),
  );
}

class _TablePicker extends StatelessWidget {
  const _TablePicker({
    required this.state,
    required this.onToggle,
    required this.onRetry,
  });
  final ReservationFormState state;
  final ValueChanged<String> onToggle;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.checking && state.availability == null) {
      return const SkeletonBox(height: 56, radius: 14);
    }
    if (state.availabilityError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            state.availabilityError!,
            style: const TextStyle(color: AppColors.dangerDark),
          ),
          TextButton(onPressed: onRetry, child: const Text('Check again')),
        ],
      );
    }
    final a = state.availability;
    if (a == null) return const SizedBox.shrink();
    final picked = state.draft.tableIds;
    final selectedCapacity = a.tables
        .where((t) => picked.contains(t.id))
        .fold<int>(0, (s, t) => s + t.capacity);
    final guests = state.draft.guests;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!a.enoughCapacity)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.triangleAlert,
                  size: 16,
                  color: AppColors.warningDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Only ${a.availableCapacity} seats are free at this time for $guests guests.',
                    style: const TextStyle(
                      color: AppColors.warningDark,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final t in a.tables)
              Builder(
                builder: (_) {
                  final isPicked = picked.contains(t.id);
                  // Tables already held by this reservation stay selectable.
                  final usable = t.available || isPicked;
                  return FilterChip(
                    avatar: Icon(
                      LucideIcons.armchair,
                      size: 16,
                      color: usable ? AppColors.brand : AppColors.muted,
                    ),
                    label: Text('${t.number} · ${t.capacity}'),
                    tooltip: usable ? t.location : 'Not free at this time',
                    selected: isPicked,
                    onSelected: usable ? (_) => onToggle(t.id) : null,
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          picked.isEmpty
              ? 'Optional: tables can be assigned later.'
              : 'Selected seats: $selectedCapacity of $guests guests',
          style: TextStyle(
            fontSize: 12.5,
            color: picked.isNotEmpty && selectedCapacity < guests
                ? AppColors.dangerDark
                : AppColors.inkSoft,
          ),
        ),
      ],
    );
  }
}
