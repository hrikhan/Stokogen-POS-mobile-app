import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/shift.dart';
import '../../domain/usecases/staff_usecases.dart';
import '../bloc/staff_options_cubit.dart';
import '../bloc/submit_cubit.dart';
import '../utils/branch_time.dart';
import '../widgets/form_fields.dart';

/// Same shift for many staff on many dates (max 100 staff, 31 dates).
class BulkShiftPage extends StatelessWidget {
  const BulkShiftPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => SubmitCubit()),
      BlocProvider(
        create: (_) =>
            sl<StaffOptionsCubit>(param1: selectedBranchId(context))..load(),
      ),
    ],
    child: const _BulkForm(),
  );
}

class _BulkForm extends StatefulWidget {
  const _BulkForm();

  @override
  State<_BulkForm> createState() => _BulkFormState();
}

class _BulkFormState extends State<_BulkForm> {
  final Set<String> _staff = {};
  final Set<DateTime> _dates = {};
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 17, minute: 0);
  final _break = TextEditingController(text: '60');
  String? _error;
  int _count = 0;

  @override
  void dispose() {
    _break.dispose();
    super.dispose();
  }

  void _addNextDays(int n) {
    final t = DateTime.now();
    setState(() {
      for (var i = 0; i < n; i++) {
        _dates.add(DateTime(t.year, t.month, t.day + i));
      }
    });
  }

  void _save() {
    final brk = int.tryParse(_break.text.trim()) ?? 0;
    var len =
        (_end.hour * 60 + _end.minute) - (_start.hour * 60 + _start.minute);
    if (len < 0) len += 24 * 60;
    String? err;
    if (_staff.isEmpty) {
      err = 'Select at least one staff member.';
    } else if (_dates.isEmpty) {
      err = 'Add at least one date.';
    } else if (_staff.length > 100 || _dates.length > 31) {
      err = 'At most 100 staff and 31 dates at once.';
    } else if (len == 0) {
      err = 'Start and end time cannot be the same.';
    } else if (brk < 0 || brk >= len) {
      err = 'Break must be shorter than the shift.';
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() => _error = null);
    final dates = _dates.toList()..sort();
    _count = _staff.length * dates.length;
    final input = BulkShiftInput(
      staffIds: _staff.toList(),
      dates: [for (final d in dates) ymd.format(d)],
      startTime: hhmm(_start),
      endTime: hhmm(_end),
      breakMinutes: brk,
      branchId: selectedBranchId(context),
    );
    context.read<SubmitCubit>().run(
      () => sl<CreateBulkShiftsUseCase>()(input),
      successMessage: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = _dates.toList()..sort();
    return BlocListener<SubmitCubit, SubmitState>(
      listener: (context, s) {
        if (s.done) {
          showAppSnack(context, '$_count shifts created');
          context.pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Add shifts in bulk')),
        body: BlocBuilder<SubmitCubit, SubmitState>(
          builder: (context, s) {
            final opts = context.watch<StaffOptionsCubit>().state;
            final msg = s.error ?? _error;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                if (msg != null) ErrorBanner(msg),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Staff (${_staff.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: opts.staff.isEmpty
                          ? null
                          : () => setState(() {
                              if (_staff.length == opts.staff.length) {
                                _staff.clear();
                              } else {
                                _staff.addAll(opts.staff.map((e) => e.id));
                              }
                            }),
                      child: Text(
                        _staff.length == opts.staff.length &&
                                opts.staff.isNotEmpty
                            ? 'Clear'
                            : 'Select all',
                      ),
                    ),
                  ],
                ),
                if (opts.loading)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (opts.error != null)
                  ErrorBanner(opts.error!)
                else
                  NeuContainer(
                    depth: NeuDepth.raisedSm,
                    radius: AppRadius.md,
                    child: Column(
                      children: [
                        for (final e in opts.staff)
                          CheckboxListTile(
                            dense: true,
                            value: _staff.contains(e.id),
                            activeColor: AppColors.brand,
                            title: Text(e.fullName),
                            subtitle: Text(e.role.label),
                            onChanged: (v) => setState(
                              () => v == true
                                  ? _staff.add(e.id)
                                  : _staff.remove(e.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Dates (${_dates.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final d in dates)
                      InputChip(
                        label: Text(DateFormat('EEE d MMM').format(d)),
                        onDeleted: () => setState(() => _dates.remove(d)),
                      ),
                    ActionChip(
                      avatar: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('Add date'),
                      onPressed: () async {
                        final d = await pickDate(context, DateTime.now());
                        if (d != null) {
                          setState(
                            () => _dates.add(DateTime(d.year, d.month, d.day)),
                          );
                        }
                      },
                    ),
                    ActionChip(
                      label: const Text('Next 7 days'),
                      onPressed: () => _addNextDays(7),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: NeuPickerField(
                        label: 'Start',
                        value: BranchTime.hm12(hhmm(_start)),
                        icon: LucideIcons.sunrise,
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: _start,
                          );
                          if (t != null) setState(() => _start = t);
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: NeuPickerField(
                        label: 'End',
                        value: BranchTime.hm12(hhmm(_end)),
                        icon: LucideIcons.sunset,
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: _end,
                          );
                          if (t != null) setState(() => _end = t);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuTextField(
                  controller: _break,
                  label: 'Break (minutes)',
                  prefixIcon: LucideIcons.coffee,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'All or nothing: if any shift overlaps an existing one, nothing is created.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: AppSpacing.xl),
                NeuButton(
                  label: 'Create ${_staff.length * _dates.length} shifts',
                  icon: LucideIcons.calendarCheck,
                  loading: s.submitting,
                  onPressed: _save,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
