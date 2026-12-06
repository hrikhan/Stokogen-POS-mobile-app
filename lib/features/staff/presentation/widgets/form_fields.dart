import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../branch/presentation/branch_cubit.dart';

/// True when the subscription is expired/suspended (writes return 402).
bool isReadOnly(BuildContext context) =>
    context.read<AuthBloc>().state.user?.isReadOnly ?? false;

String branchZone(BuildContext context) =>
    context.read<BranchCubit>().state.selected?.timeZone ?? 'UTC';

String? selectedBranchId(BuildContext context) =>
    context.read<BranchCubit>().state.selected?.id;

final ymd = DateFormat('yyyy-MM-dd');
final niceDate = DateFormat('EEE, d MMM yyyy');

String hhmm(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? parseHm(String? s) {
  final p = (s ?? '').split(':');
  if (p.length < 2) return null;
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  return (h == null || m == null) ? null : TimeOfDay(hour: h, minute: m);
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: AppSpacing.xs),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
    ),
  );
}

/// Inset dropdown.
class NeuDropdown<T> extends StatelessWidget {
  const NeuDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.icon,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FieldLabel(label),
      NeuContainer(
        depth: NeuDepth.inset,
        radius: AppRadius.md,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            isExpanded: true,
            value: value,
            hint: Text(
              hint ?? 'Select',
              style: const TextStyle(color: AppColors.muted),
            ),
            icon: Icon(
              icon ?? LucideIcons.chevronDown,
              size: 18,
              color: AppColors.muted,
            ),
            dropdownColor: context.neu.base,
            borderRadius: AppRadius.mdAll,
            items: items,
            onChanged: onChanged,
          ),
        ),
      ),
    ],
  );
}

/// Tap-to-pick field (date / time / anything) rendered as an inset box.
class NeuPickerField extends StatelessWidget {
  const NeuPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FieldLabel(label),
      InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: enabled ? onTap : null,
        child: NeuContainer(
          depth: NeuDepth.inset,
          radius: AppRadius.md,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.muted),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  value ?? 'Select',
                  style: TextStyle(
                    color: value == null ? AppColors.muted : null,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

Future<DateTime?> pickDate(
  BuildContext context,
  DateTime initial, {
  DateTime? first,
  DateTime? last,
}) => showDatePicker(
  context: context,
  initialDate: initial,
  firstDate: first ?? DateTime(2020),
  lastDate: last ?? DateTime(2100),
);

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColors.dangerSoft,
      borderRadius: AppRadius.mdAll,
    ),
    child: Row(
      children: [
        const Icon(
          LucideIcons.circleAlert,
          size: 18,
          color: AppColors.dangerDark,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.dangerDark, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Delete',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Role -> display label for API role codes.
String roleLabel(String? api) => switch (api) {
  'BUSINESS_ADMIN' => 'Business Admin',
  'MANAGER' => 'Manager',
  'CASHIER' => 'Cashier',
  'WAITER' => 'Waiter',
  'KITCHEN' => 'Kitchen',
  'INVENTORY_MANAGER' => 'Inventory Manager',
  'WAREHOUSE_INCHARGE' => 'Warehouse Incharge',
  _ => api ?? '',
};
