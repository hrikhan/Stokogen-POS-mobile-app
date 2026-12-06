import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/business_entities.dart';

/// Searchable bottom-sheet picker (time zones, currencies).
Future<RefOption?> pickOption(
  BuildContext context, {
  required String title,
  required List<RefOption> options,
  String? selectedCode,
  bool allowClear = false,
  String clearLabel = 'Use business default',
}) {
  return showModalBottomSheet<RefOption>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => _PickerSheet(
      title: title,
      options: options,
      selectedCode: selectedCode,
      allowClear: allowClear,
      clearLabel: clearLabel,
    ),
  );
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.options,
    required this.selectedCode,
    required this.allowClear,
    required this.clearLabel,
  });

  final String title;
  final List<RefOption> options;
  final String? selectedCode;
  final bool allowClear;
  final String clearLabel;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.options
        .where(
          (o) => _q.isEmpty || o.label.toLowerCase().contains(_q.toLowerCase()),
        )
        .toList();
    final height = MediaQuery.of(context).size.height * 0.75;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  NeuTextField(
                    hint: 'Search',
                    prefixIcon: LucideIcons.search,
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length + (widget.allowClear ? 1 : 0),
                itemBuilder: (_, i) {
                  if (widget.allowClear && i == 0) {
                    return ListTile(
                      leading: const Icon(LucideIcons.rotateCcw),
                      title: Text(widget.clearLabel),
                      onTap: () =>
                          Navigator.pop(context, const RefOption('', '')),
                    );
                  }
                  final o = filtered[i - (widget.allowClear ? 1 : 0)];
                  final sel = o.code == widget.selectedCode;
                  return ListTile(
                    title: Text(o.label),
                    trailing: sel
                        ? const Icon(LucideIcons.check, color: AppColors.brand)
                        : null,
                    onTap: () => Navigator.pop(context, o),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Read-only looking field that opens a picker on tap.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = 'Select',
    this.icon,
  });

  final String label;
  final String value;
  final String placeholder;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(
          bottom: AppSpacing.sm,
          left: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontSize: 14),
        ),
      ),
      GestureDetector(
        onTap: onTap,
        child: NeuContainer(
          depth: NeuDepth.inset,
          radius: AppRadius.md,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppColors.muted),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Text(
                  value.isEmpty ? placeholder : value,
                  style: TextStyle(
                    color: value.isEmpty ? AppColors.muted : AppColors.ink,
                  ),
                ),
              ),
              if (onTap != null)
                const Icon(
                  LucideIcons.chevronsUpDown,
                  size: 18,
                  color: AppColors.muted,
                ),
            ],
          ),
        ),
      ),
    ],
  );
}
