import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/entities/business_entities.dart';
import '../../domain/usecases/settings_usecases.dart';
import '../cubit/branches_cubit.dart';
import '../widgets/edit_permission.dart';
import '../widgets/option_picker.dart';

class BranchesPage extends StatelessWidget {
  const BranchesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<BranchCubit>();
    return BlocProvider(
      create: (_) => BranchesCubit(
        list: sl<ListBranchesAdmin>(),
        create: sl<CreateBranch>(),
        update: sl<UpdateBranch>(),
        delete: sl<DeleteBranch>(),
        // Keep the app-wide branch picker in sync after create/edit/delete.
        onChanged: () => user.load(),
      )..load(),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BranchesCubit>();
    final canEdit = canEditBranches(context);
    final canCreate = canEdit && isBusinessAdmin(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Branches')),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              foregroundColor: Colors.white,
              icon: const Icon(LucideIcons.plus),
              label: const Text('Add branch'),
              onPressed: () => _openForm(context, null),
            )
          : null,
      body: BlocConsumer<BranchesCubit, BranchesState>(
        listenWhen: (p, c) =>
            c.notice != null ||
            (p.error != c.error &&
                c.error != null &&
                c.status != BranchesStatus.error),
        listener: (context, s) {
          if (s.notice != null) showAppSnack(context, s.notice!);
          if (s.error != null && s.status != BranchesStatus.error) {
            showAppSnack(context, s.error!, error: true);
          }
        },
        builder: (context, s) {
          switch (s.status) {
            case BranchesStatus.loading:
              return const SkeletonList();
            case BranchesStatus.error:
              return ErrorState(
                message: s.error ?? 'Could not load branches.',
                onRetry: cubit.load,
              );
            case BranchesStatus.empty:
              return const EmptyState(
                icon: LucideIcons.store,
                title: 'No branches yet',
                message: 'Add your first branch to get started.',
              );
            case BranchesStatus.ready:
              return RefreshIndicator(
                onRefresh: cubit.load,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    100,
                  ),
                  itemCount: s.branches.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (_, i) => _BranchCard(
                    branch: s.branches[i],
                    onTap: canEdit
                        ? () => _openForm(context, s.branches[i])
                        : null,
                  ),
                ),
              );
          }
        },
      ),
    );
  }

  Future<void> _openForm(BuildContext context, BranchDetail? branch) async {
    final cubit = context.read<BranchesCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _BranchForm(branch: branch, canDelete: isBusinessAdmin(context)),
      ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  const _BranchCard({required this.branch, required this.onTap});
  final BranchDetail branch;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: NeuContainer(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.store, color: AppColors.brand),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  branch.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusPill(
                branch.isActive ? 'Active' : 'Inactive',
                tone: branch.isActive ? PillTone.success : PillTone.neutral,
              ),
            ],
          ),
          if (branch.address != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(branch.address!),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              StatusPill('VAT ${branch.vatPercent}%', tone: PillTone.info),
              StatusPill(branch.effectiveTimeZone, icon: LucideIcons.clock),
              if (branch.openingTime != null && branch.closingTime != null)
                StatusPill(
                  '${_hm(branch.openingTime!)}–${_hm(branch.closingTime!)}',
                ),
              if (branch.managerName != null)
                StatusPill(branch.managerName!, icon: LucideIcons.user),
            ],
          ),
        ],
      ),
    ),
  );

  static String _hm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
}

class _BranchForm extends StatefulWidget {
  const _BranchForm({required this.branch, required this.canDelete});
  final BranchDetail? branch;
  final bool canDelete;

  @override
  State<_BranchForm> createState() => _BranchFormState();
}

class _BranchFormState extends State<_BranchForm> {
  late final _name = TextEditingController(text: widget.branch?.name ?? '');
  late final _address = TextEditingController(
    text: widget.branch?.address ?? '',
  );
  late final _phone = TextEditingController(text: widget.branch?.phone ?? '');
  late final _map = TextEditingController(text: widget.branch?.mapUrl ?? '');
  late final _vat = TextEditingController(
    text: widget.branch?.vatPercent ?? '',
  );
  late String _tz = widget.branch?.timeZone ?? '';
  late bool _active = widget.branch?.isActive ?? true;
  late TimeOfDay? _open = _parse(widget.branch?.openingTime);
  late TimeOfDay? _close = _parse(widget.branch?.closingTime);
  String? _nameError;

  static TimeOfDay? _parse(String? t) {
    if (t == null || t.length < 5) return null;
    return TimeOfDay(
      hour: int.tryParse(t.substring(0, 2)) ?? 0,
      minute: int.tryParse(t.substring(3, 5)) ?? 0,
    );
  }

  static String? _fmt(TimeOfDay? t) => t == null
      ? null
      : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

  @override
  void dispose() {
    for (final c in [_name, _address, _phone, _map, _vat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTz() async {
    final r = await sl<GetTimeZones>()();
    if (!mounted) return;
    r.fold((f) => showAppSnack(context, f.message, error: true), (list) async {
      final o = await pickOption(
        context,
        title: 'Branch time zone',
        options: list,
        selectedCode: _tz,
        allowClear: true,
      );
      if (o != null) setState(() => _tz = o.code);
    });
  }

  Future<void> _pickTime(bool opening) async {
    final t = await showTimePicker(
      context: context,
      initialTime:
          (opening ? _open : _close) ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (t != null) setState(() => opening ? _open = t : _close = t);
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = 'Branch name is required');
      return;
    }
    final vat = _vat.text.trim();
    final vatNum = double.tryParse(vat);
    if (vat.isNotEmpty && (vatNum == null || vatNum < 0 || vatNum > 100)) {
      showAppSnack(context, 'VAT must be between 0 and 100.', error: true);
      return;
    }
    final ok = await context.read<BranchesCubit>().save(
      widget.branch?.id,
      BranchInput(
        name: _name.text.trim(),
        address: _address.text.trim(),
        phone: _phone.text.trim(),
        mapUrl: _map.text.trim(),
        openingTime: _fmt(_open),
        closingTime: _fmt(_close),
        vatPercent: vat.isEmpty ? null : vatNum!.toStringAsFixed(2),
        timeZone: _tz,
        status: _active ? 'active' : 'inactive',
      ),
    );
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete branch?'),
        content: Text(
          '"${widget.branch!.name}" and its data may become unavailable. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final ok = await context.read<BranchesCubit>().delete(widget.branch!.id);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.select((BranchesCubit c) => c.state.saving);
    final editing = widget.branch != null;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              editing ? 'Edit branch' : 'New branch',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _name,
              label: 'Name',
              prefixIcon: LucideIcons.store,
              errorText: _nameError,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _address,
              label: 'Address',
              prefixIcon: LucideIcons.mapPin,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _phone,
              label: 'Phone',
              prefixIcon: LucideIcons.phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _map,
              label: 'Map link',
              prefixIcon: LucideIcons.map,
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _vat,
              label: 'VAT / tax (%)',
              hint: '5.00',
              prefixIcon: LucideIcons.percent,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: PickerField(
                    label: 'Opens',
                    value: _open?.format(context) ?? '',
                    icon: LucideIcons.sunrise,
                    onTap: () => _pickTime(true),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: PickerField(
                    label: 'Closes',
                    value: _close?.format(context) ?? '',
                    icon: LucideIcons.sunset,
                    onTap: () => _pickTime(false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PickerField(
              label: 'Time zone',
              value: _tz,
              placeholder: 'Use business time zone',
              icon: LucideIcons.clock,
              onTap: _pickTz,
            ),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: AppSpacing.md),
            NeuButton(
              label: editing ? 'Save changes' : 'Create branch',
              icon: LucideIcons.save,
              loading: saving,
              onPressed: _submit,
            ),
            if (editing && widget.canDelete) ...[
              const SizedBox(height: AppSpacing.md),
              NeuButton(
                label: 'Delete branch',
                icon: LucideIcons.trash2,
                style: NeuButtonStyle.secondary,
                onPressed: saving ? null : _delete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
