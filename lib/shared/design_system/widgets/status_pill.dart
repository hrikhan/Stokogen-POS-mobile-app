import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_tokens.dart';

enum PillTone { success, warning, danger, info, neutral }

/// Status is always color + text (never shadow alone).
class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.tone = PillTone.neutral,
    this.icon,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      PillTone.success => (AppColors.successSoft, AppColors.successDark),
      PillTone.warning => (AppColors.warningSoft, AppColors.warningDark),
      PillTone.danger => (AppColors.dangerSoft, AppColors.dangerDark),
      PillTone.info => (AppColors.infoSoft, const Color(0xFF0369A1)),
      PillTone.neutral => (AppColors.brandSoft, AppColors.brandStrong),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
