import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/platform_admin.dart';
import '../bloc/list_cubits.dart';
import '../widgets/form_kit.dart';
import '../widgets/paged_scaffold.dart';

class SuperAdminsPage extends StatefulWidget {
  const SuperAdminsPage({super.key});

  @override
  State<SuperAdminsPage> createState() => _SuperAdminsPageState();
}

class _SuperAdminsPageState extends State<SuperAdminsPage> {
  late final SuperAdminsCubit _cubit = sl<SuperAdminsCubit>();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _add() =>
      showFormSheet<void>(context, (_) => _AddSuperAdminSheet(cubit: _cubit));

  Future<void> _toggle(SuperAdminAccount a) async {
    final deactivating = a.isActive;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          deactivating ? 'Deactivate ${a.email}?' : 'Reactivate ${a.email}?',
        ),
        content: Text(
          deactivating
              ? 'They will no longer be able to sign in.'
              : 'They will be able to sign in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(deactivating ? 'Deactivate' : 'Reactivate'),
          ),
        ],
      ),
    );
    if (ok == true) await _cubit.setActive(a, active: !deactivating);
  }

  @override
  Widget build(BuildContext context) => PagedScaffold<SuperAdminAccount>(
    title: 'Super admins',
    cubit: _cubit,
    searchable: false,
    emptyTitle: 'No super admins',
    emptyIcon: LucideIcons.shieldCheck,
    addLabel: 'Add',
    onAdd: _add,
    itemBuilder: (context, a) => AdminCard(
      child: Row(
        children: [
          const Icon(LucideIcons.circleUser, size: 32, color: AppColors.brand),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.email,
                  style: Theme.of(context).textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    StatusPill(
                      a.isActive ? 'Active' : 'Deactivated',
                      tone: a.isActive ? PillTone.success : PillTone.danger,
                    ),
                    if (a.lastLogin != null)
                      Text(
                        'Last sign-in ${formatDateTime(a.lastLogin)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: a.isActive ? 'Deactivate' : 'Reactivate',
            icon: Icon(
              a.isActive ? LucideIcons.userX : LucideIcons.userCheck,
              color: a.isActive ? AppColors.danger : AppColors.success,
            ),
            onPressed: () => _toggle(a),
          ),
        ],
      ),
    ),
  );
}

class _AddSuperAdminSheet extends StatefulWidget {
  const _AddSuperAdminSheet({required this.cubit});
  final SuperAdminsCubit cubit;

  @override
  State<_AddSuperAdminSheet> createState() => _AddSuperAdminSheetState();
}

class _AddSuperAdminSheetState extends State<_AddSuperAdminSheet> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validate() {
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) {
      return 'Enter a valid email address.';
    }
    if (_password.text.length < 8) {
      return 'The password must be at least 8 characters.';
    }
    if (_password.text != _confirm.text) {
      return 'The passwords do not match.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await widget.cubit.register(
      _email.text.trim(),
      _password.text,
      _confirm.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = widget.cubit.state.feedback?.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Add super admin',
    submitLabel: 'Add',
    busy: _busy,
    error: _error,
    onSubmit: _submit,
    children: [
      NeuTextField(
        controller: _email,
        label: 'Email',
        hint: 'support@stokogen.com',
        prefixIcon: LucideIcons.mail,
        keyboardType: TextInputType.emailAddress,
      ),
      gap,
      NeuTextField(
        controller: _password,
        label: 'Password',
        hint: 'At least 8 characters',
        prefixIcon: LucideIcons.lock,
        obscure: true,
      ),
      gap,
      NeuTextField(
        controller: _confirm,
        label: 'Confirm password',
        hint: 'Repeat the password',
        prefixIcon: LucideIcons.lock,
        obscure: true,
      ),
    ],
  );
}
