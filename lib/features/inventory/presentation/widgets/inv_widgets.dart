import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';

/// Standard list card used across inventory screens.
class InvTile extends StatelessWidget {
  const InvTile({
    super.key,
    required this.title,
    this.subtitle,
    this.caption,
    this.leading = LucideIcons.package,
    this.trailing,
    this.badges = const [],
    this.onTap,
    this.menu,
  });

  final String title;
  final String? subtitle;
  final String? caption;
  final IconData leading;
  final Widget? trailing;
  final List<Widget> badges;
  final VoidCallback? onTap;

  /// Popup menu entries (label -> callback). Shown only when non-empty.
  final Map<String, VoidCallback>? menu;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final card = NeuContainer(
      depth: NeuDepth.raisedSm,
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(leading, color: AppColors.brand, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: t.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (caption != null && caption!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    caption!,
                    style: t.bodyMedium?.copyWith(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(spacing: 6, runSpacing: 6, children: badges),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
          if (menu != null && menu!.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Actions',
              icon: const Icon(
                LucideIcons.ellipsisVertical,
                color: AppColors.muted,
              ),
              onSelected: (k) => menu![k]?.call(),
              itemBuilder: (_) => [
                for (final k in menu!.keys)
                  PopupMenuItem(value: k, child: Text(k)),
              ],
            ),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(borderRadius: AppRadius.lgAll, onTap: onTap, child: card);
  }
}

/// Inset dropdown matching [NeuTextField].
class NeuDropdown<T> extends StatelessWidget {
  const NeuDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.labelOf,
    this.hint,
    this.errorText,
  });

  final String label;
  final List<T> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String Function(T) labelOf;
  final String? hint;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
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
        NeuContainer(
          depth: NeuDepth.inset,
          radius: AppRadius.md,
          borderColor: errorText != null ? AppColors.danger : null,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              isExpanded: true,
              value: value,
              hint: Text(
                hint ?? 'Select',
                style: const TextStyle(color: AppColors.muted),
              ),
              icon: const Icon(
                LucideIcons.chevronDown,
                size: 18,
                color: AppColors.muted,
              ),
              borderRadius: AppRadius.mdAll,
              dropdownColor: context.neu.base,
              items: [
                for (final i in items)
                  DropdownMenuItem(
                    value: i,
                    child: Text(labelOf(i), overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.xs,
              left: AppSpacing.xs,
            ),
            child: Text(
              errorText!,
              style: const TextStyle(color: AppColors.dangerDark, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

/// Keyboard-aware container for form bottom sheets.
class FormSheet extends StatelessWidget {
  const FormSheet({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xl),
              for (final c in children) ...[
                c,
                const SizedBox(height: AppSpacing.lg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens [builder] in a rounded bottom sheet; resolves to `true` when saved.
Future<bool> showFormSheet(BuildContext context, WidgetBuilder builder) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.neu.base,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: builder,
  );
  return ok ?? false;
}

Future<bool> confirmAction(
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
  return ok ?? false;
}
