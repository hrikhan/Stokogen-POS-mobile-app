import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/shift.dart';
import '../../domain/usecases/staff_usecases.dart';
import '../bloc/staff_options_cubit.dart';
import '../bloc/submit_cubit.dart';
import '../utils/branch_time.dart';
import '../widgets/form_fields.dart';
import 'shifts_page.dart' show ShiftFormArgs;

class ShiftFormPage extends StatelessWidget {
  const ShiftFormPage({super.key, this.args = const ShiftFormArgs()});
  final ShiftFormArgs args;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => SubmitCubit()),
      BlocProvider(
        create: (_) =>
            sl<StaffOptionsCubit>(param1: selectedBranchId(context))..load(),
      ),
    ],
    child: _ShiftForm(args: args),
  );
}

class _ShiftForm extends StatefulWidget {
  const _ShiftForm({required this.args});
  final ShiftFormArgs args;

  @override
  State<_ShiftForm> createState() => _ShiftFormState();
}

class _ShiftFormState extends State<_ShiftForm> {
  Shift? get _shift => widget.args.shift;

  late String? _staffId = _shift?.staffId ?? widget.args.staffId;
  late DateTime _date = DateTime.tryParse(_shift?.date ?? '') ?? DateTime.now();
  late TimeOfDay _start =
      parseHm(_shift?.startTime) ?? const TimeOfDay(hour: 9, minute: 0);
  late TimeOfDay _end =
      parseHm(_shift?.endTime) ?? const TimeOfDay(hour: 17, minute: 0);
  late final _break = TextEditingController(
    text: '${_shift?.breakMinutes ?? 0}',
  );
  late final _note = TextEditingController(text: _shift?.note);
  String? _error;

  @override
  void dispose() {
    _break.dispose();
    _note.dispose();
    super.dispose();
  }

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  void _save() {
    final brk = int.tryParse(_break.text.trim()) ?? 0;
    var len = _minutes(_end) - _minutes(_start);
    if (len < 0) len += 24 * 60; // ends next day
    String? err;
    if (_staffId == null) {
      err = 'Select a staff member.';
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
    final input = ShiftInput(
      id: _shift?.id,
      staffId: _staffId!,
      branchId: selectedBranchId(context),
      date: ymd.format(_date),
      startTime: hhmm(_start),
      endTime: hhmm(_end),
      breakMinutes: brk,
      note: _note.text.trim(),
    );
    context.read<SubmitCubit>().run(
      () => sl<SaveShiftUseCase>()(input),
      successMessage: _shift == null ? 'Shift created' : 'Shift updated',
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = _shift != null;
    return BlocListener<SubmitCubit, SubmitState>(
      listener: (context, s) {
        if (s.done) {
          showAppSnack(context, s.message ?? 'Saved');
          context.pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(editing ? 'Edit shift' : 'Add shift')),
        body: BlocBuilder<SubmitCubit, SubmitState>(
          builder: (context, s) {
            final staff = context.watch<StaffOptionsCubit>().state;
            final msg = s.error ?? _error;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                if (msg != null) ErrorBanner(msg),
                if (staff.error != null) ErrorBanner(staff.error!),
                NeuDropdown<String>(
                  label: 'Staff member',
                  hint: staff.loading ? 'Loading…' : 'Select staff',
                  value: staff.staff.any((e) => e.id == _staffId)
                      ? _staffId
                      : null,
                  items: [
                    for (final e in staff.staff)
                      DropdownMenuItem(
                        value: e.id,
                        child: Text('${e.fullName} · ${e.role.label}'),
                      ),
                  ],
                  onChanged: editing
                      ? null
                      : (v) => setState(() => _staffId = v),
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuPickerField(
                  label: 'Date',
                  value: niceDate.format(_date),
                  icon: LucideIcons.calendar,
                  onTap: () async {
                    final d = await pickDate(context, _date);
                    if (d != null) setState(() => _date = d);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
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
                if (_minutes(_end) < _minutes(_start))
                  const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'Ends the next day.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                NeuTextField(
                  controller: _break,
                  label: 'Break (minutes)',
                  prefixIcon: LucideIcons.coffee,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuTextField(
                  controller: _note,
                  label: 'Note (optional)',
                  hint: 'e.g. Lunch shift',
                  prefixIcon: LucideIcons.stickyNote,
                ),
                const SizedBox(height: AppSpacing.xl),
                NeuButton(
                  label: editing ? 'Save changes' : 'Create shift',
                  icon: LucideIcons.check,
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
