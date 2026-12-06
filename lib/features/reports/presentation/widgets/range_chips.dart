import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/report_entities.dart';

/// Today / 7 days / 30 days / custom date range selector.
class RangeChips extends StatelessWidget {
  const RangeChips({
    super.key,
    required this.range,
    required this.onChanged,
    this.showToday = true,
  });

  final DateRange range;
  final ValueChanged<DateRange> onChanged;
  final bool showToday;

  @override
  Widget build(BuildContext context) {
    final options = <(String, DateRange)>[
      if (showToday) ('Today', DateRange.today()),
      ('7 days', DateRange.lastDays(7)),
      ('30 days', DateRange.lastDays(30)),
    ];
    final presetSelected = options.any((o) => o.$2 == range);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (final o in options) ...[
            _Chip(
              label: o.$1,
              selected: o.$2 == range,
              onTap: () => onChanged(o.$2),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          _Chip(
            label: presetSelected
                ? 'Custom'
                : '${range.fromParam} → ${range.toParam}',
            icon: LucideIcons.calendarRange,
            selected: !presetSelected,
            onTap: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime.now().subtract(
                  const Duration(days: 365 * 3),
                ),
                lastDate: DateTime.now(),
                initialDateRange: DateTimeRange(
                  start: range.from,
                  end: range.to,
                ),
              );
              if (picked == null) return;
              if (picked.end.difference(picked.start).inDays + 1 > 366) {
                if (context.mounted) {
                  showAppSnack(
                    context,
                    'Pick a range of 366 days or less.',
                    error: true,
                  );
                }
                return;
              }
              onChanged(DateRange(picked.start, picked.end));
            },
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.brandStrong : AppColors.inkSoft;
    return GestureDetector(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: NeuContainer(
          depth: selected ? NeuDepth.inset : NeuDepth.raisedSm,
          radius: AppRadius.pill,
          borderColor: selected ? AppColors.brand : null,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
