import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities/announcement.dart';
import '../bloc/live_announcements_cubit.dart';

/// Dismissible platform announcements (colour by level).
///
/// Needs a `BlocProvider<LiveAnnouncementsCubit>` above it, with `load()` called
/// once after sign-in. Renders nothing when there is nothing to show.
class AnnouncementBanner extends StatelessWidget {
  const AnnouncementBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.select((LiveAnnouncementsCubit c) => c.state.visible);
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(children: [for (final a in items) _Item(a)]);
  }
}

class _Item extends StatelessWidget {
  const _Item(this.a);
  final LiveAnnouncement a;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (a.level) {
      AnnouncementLevel.info => (
        AppColors.infoSoft,
        const Color(0xFF0369A1),
        LucideIcons.info,
      ),
      AnnouncementLevel.warning => (
        AppColors.warningSoft,
        AppColors.warningDark,
        LucideIcons.triangleAlert,
      ),
      AnnouncementLevel.critical => (
        AppColors.dangerSoft,
        AppColors.dangerDark,
        LucideIcons.octagonAlert,
      ),
    };
    return Container(
      width: double.infinity,
      color: bg,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.title,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  a.message,
                  style: TextStyle(color: fg, fontSize: 12.5, height: 1.3),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            visualDensity: VisualDensity.compact,
            icon: Icon(LucideIcons.x, size: 18, color: fg),
            onPressed: () =>
                context.read<LiveAnnouncementsCubit>().dismiss(a.id),
          ),
        ],
      ),
    );
  }
}
