import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/usecases/staff_usecases.dart';
import '../bloc/staff_options_cubit.dart';
import '../bloc/submit_cubit.dart';
import '../utils/branch_time.dart';
import '../widgets/form_fields.dart';
import 'attendance_page.dart' show AttendanceFormArgs;

/// Manual attendance entry / correction. Times are entered in the branch
/// time zone and sent as UTC. A note is required on every change.
class AttendanceFormPage extends StatelessWidget {
  const AttendanceFormPage({super.key, this.args = const AttendanceFormArgs()});
  final AttendanceFormArgs args;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => SubmitCubit()),
      BlocProvider(
        create: (_) =>
            sl<StaffOptionsCubit>(param1: selectedBranchId(context))..load(),
      ),
    ],
    child: _AttendanceForm(args: args),
  );
}

class _AttendanceForm extends StatefulWidget {
  const _AttendanceForm({required this.args});
  final AttendanceFormArgs args;

  @override
  State<_AttendanceForm> createState() => _AttendanceFormState();
}

class _AttendanceFormState extends State<_AttendanceForm> {
  AttendanceRecord? get _rec => widget.args.record;

  late final String _zone = branchZone(context);
  late String? _staffId = _rec?.staffId ?? widget.args.staffId;
  late DateTime _in = _rec == null
      ? _roundedNow()
      : BranchTime.toLocal(_rec!.clockIn, _zone);
  late DateTime? _out = _rec?.clockOut == null
      ? null
      : BranchTime.toLocal(_rec!.clockOut!, _zone);
  late bool _hasOut = _rec == null ? true : _rec!.clockOut != null;
  late final _note = TextEditingController(
    text: _rec?.source == 'MANUAL' ? _rec?.note : '',
  );
  String? _error;

  DateTime _roundedNow() {
    final n = BranchTime.nowLocal(_zone);
    return DateTime(n.year, n.month, n.day, n.hour, n.minute);
  }

  @override
  void initState() {
    super.initState();
    _out ??= _in.add(const Duration(hours: 8)).isAfter(_roundedNow())
        ? _roundedNow()
        : _in.add(const Duration(hours: 8));
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final d = await pickDate(
      context,
      initial,
      last: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null || !mounted) return null;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  void _save() {
    String? err;
    final now = _roundedNow().add(const Duration(minutes: 1));
    if (_staffId == null) {
      err = 'Select a staff member.';
    } else if (_in.isAfter(now)) {
      err = 'Clock-in cannot be in the future.';
    } else if (_hasOut && _out != null && !_out!.isAfter(_in)) {
      err = 'Clock-out must be after clock-in.';
    } else if (_hasOut && _out != null && _out!.isAfter(now)) {
      err = 'Clock-out cannot be in the future.';
    } else if (_note.text.trim().isEmpty) {
      err = 'A note is required (reason for the manual entry).';
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() => _error = null);
    final input = AttendanceInput(
      id: _rec?.id,
      staffId: _staffId!,
      branchId: selectedBranchId(context),
      clockIn: BranchTime.toUtc(_in, _zone),
      clockOut: _hasOut && _out != null ? BranchTime.toUtc(_out!, _zone) : null,
      note: _note.text,
    );
    context.read<SubmitCubit>().run(
      () => sl<SaveAttendanceUseCase>()(input),
      successMessage: _rec == null
          ? 'Attendance recorded'
          : 'Attendance updated',
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = _rec != null;
    final f = DateFormat('EEE, d MMM · h:mm a');
    return BlocListener<SubmitCubit, SubmitState>(
      listener: (context, s) {
        if (s.done) {
          showAppSnack(context, s.message ?? 'Saved');
          context.pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(editing ? 'Edit attendance' : 'Manual attendance'),
        ),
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
                  label: 'Clock in ($_zone)',
                  value: f.format(_in),
                  icon: LucideIcons.logIn,
                  onTap: () async {
                    final d = await _pickDateTime(_in);
                    if (d != null) setState(() => _in = d);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Has clocked out'),
                  subtitle: const Text('Off = still on duty.'),
                  value: _hasOut,
                  activeThumbColor: AppColors.brand,
                  onChanged: editing && _rec!.clockOut != null
                      ? null
                      : (v) => setState(() => _hasOut = v),
                ),
                if (_hasOut)
                  NeuPickerField(
                    label: 'Clock out ($_zone)',
                    value: _out == null ? null : f.format(_out!),
                    icon: LucideIcons.logOut,
                    onTap: () async {
                      final d = await _pickDateTime(_out ?? _in);
                      if (d != null) setState(() => _out = d);
                    },
                  ),
                const SizedBox(height: AppSpacing.lg),
                NeuTextField(
                  controller: _note,
                  label: 'Note (required)',
                  hint: 'e.g. Forgot to clock in',
                  prefixIcon: LucideIcons.stickyNote,
                ),
                const SizedBox(height: AppSpacing.xl),
                NeuButton(
                  label: editing ? 'Save changes' : 'Save record',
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
