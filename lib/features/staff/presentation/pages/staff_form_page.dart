import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/entities/staff_member.dart';
import '../../domain/usecases/staff_usecases.dart';
import '../bloc/submit_cubit.dart';
import '../widgets/form_fields.dart';

class StaffFormPage extends StatelessWidget {
  const StaffFormPage({super.key, this.staff});
  final StaffMember? staff;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SubmitCubit(),
    child: _StaffForm(staff: staff),
  );
}

class _StaffForm extends StatefulWidget {
  const _StaffForm({this.staff});
  final StaffMember? staff;

  @override
  State<_StaffForm> createState() => _StaffFormState();
}

class _StaffFormState extends State<_StaffForm> {
  late final _name = TextEditingController(text: widget.staff?.fullName);
  late final _email = TextEditingController(text: widget.staff?.email);
  late final _phone = TextEditingController(text: widget.staff?.phone);
  late UserRole _role = widget.staff?.role ?? UserRole.waiter;
  late bool _active = widget.staff?.active ?? true;
  late DateTime _joinDate =
      DateTime.tryParse(widget.staff?.joinDate ?? '') ?? DateTime.now();
  String? _branchId;
  String? _error;

  bool get _editing => widget.staff != null;

  @override
  void initState() {
    super.initState();
    _branchId = widget.staff?.branchId ?? selectedBranchId(context);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  List<UserRole> _allowedRoles(UserRole me) => [
    UserRole.manager,
    UserRole.cashier,
    UserRole.waiter,
    UserRole.kitchen,
    UserRole.inventoryManager,
    UserRole.warehouseIncharge,
    if (me == UserRole.businessAdmin) UserRole.businessAdmin,
  ];

  void _save() {
    final email = _email.text.trim();
    String? err;
    if (_name.text.trim().isEmpty) {
      err = 'Enter the full name.';
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      err = 'Enter a valid email address.';
    } else if (_role != UserRole.businessAdmin && _branchId == null) {
      err = 'Select a branch.';
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() => _error = null);
    final input = StaffInput(
      id: widget.staff?.id,
      fullName: _name.text,
      email: email,
      phone: _phone.text,
      role: _role,
      active: _active,
      joinDate: ymd.format(_joinDate),
      branchId: _role == UserRole.businessAdmin ? null : _branchId,
    );
    context.read<SubmitCubit>().run(
      () => sl<SaveStaffUseCase>()(input),
      successMessage: _editing
          ? 'Staff updated'
          : 'Staff created. Login details were emailed.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.select((AuthBloc b) => b.state.user!.role);
    final branches = context.select((BranchCubit b) => b.state.branches);
    final roles = _allowedRoles(me);

    return BlocListener<SubmitCubit, SubmitState>(
      listener: (context, s) {
        if (s.done) {
          showAppSnack(context, s.message ?? 'Saved');
          context.pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_editing ? 'Edit staff' : 'Add staff')),
        body: BlocBuilder<SubmitCubit, SubmitState>(
          builder: (context, s) {
            final msg = s.error ?? _error;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                if (msg != null) ErrorBanner(msg),
                NeuTextField(
                  controller: _name,
                  label: 'Full name',
                  hint: 'Jane Doe',
                  prefixIcon: LucideIcons.user,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuTextField(
                  controller: _email,
                  label: 'Email (login)',
                  hint: 'jane@restaurant.com',
                  prefixIcon: LucideIcons.mail,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuTextField(
                  controller: _phone,
                  label: 'Phone (optional)',
                  hint: '01700000000',
                  prefixIcon: LucideIcons.phone,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuDropdown<UserRole>(
                  label: 'Role',
                  value: roles.contains(_role) ? _role : null,
                  items: [
                    for (final r in roles)
                      DropdownMenuItem(value: r, child: Text(r.label)),
                  ],
                  onChanged: (v) => setState(() => _role = v ?? _role),
                ),
                if (_role != UserRole.businessAdmin) ...[
                  const SizedBox(height: AppSpacing.lg),
                  NeuDropdown<String>(
                    label: 'Branch',
                    value: branches.any((b) => b.id == _branchId)
                        ? _branchId
                        : null,
                    items: [
                      for (final b in branches)
                        DropdownMenuItem(value: b.id, child: Text(b.name)),
                    ],
                    onChanged: (v) => setState(() => _branchId = v),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                NeuPickerField(
                  label: 'Join date',
                  value: niceDate.format(_joinDate),
                  icon: LucideIcons.calendar,
                  onTap: () async {
                    final d = await pickDate(context, _joinDate);
                    if (d != null) setState(() => _joinDate = d);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  subtitle: const Text('Inactive staff cannot sign in.'),
                  value: _active,
                  activeThumbColor: AppColors.brand,
                  onChanged: (v) => setState(() => _active = v),
                ),
                const SizedBox(height: AppSpacing.xl),
                NeuButton(
                  label: _editing ? 'Save changes' : 'Create staff',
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
