import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/branch/presentation/branch_cubit.dart';
import '../design_system/design_system.dart';

/// Put in an AppBar's `actions`. Shows current branch; tap to switch
/// (only when the user has more than one branch).
class BranchChip extends StatelessWidget {
  const BranchChip({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<BranchCubit>().state;
    final sel = s.selected;
    if (sel == null) return const SizedBox.shrink();
    final multi = s.branches.length > 1;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: Material(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: multi ? () => _pick(context, s) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.mapPin, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    sel.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (multi) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    LucideIcons.chevronDown,
                    size: 16,
                    color: Colors.white,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context, BranchState s) async {
    final cubit = context.read<BranchCubit>();
    final b = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final br in s.branches)
              ListTile(
                leading: const Icon(LucideIcons.store),
                title: Text(br.name),
                subtitle: br.address == null ? null : Text(br.address!),
                trailing: br.id == s.selected?.id
                    ? const Icon(LucideIcons.check, color: AppColors.brand)
                    : null,
                onTap: () => Navigator.pop(c, br.id),
              ),
          ],
        ),
      ),
    );
    final picked = s.branches.where((x) => x.id == b).firstOrNull;
    if (picked != null) cubit.select(picked);
  }
}
