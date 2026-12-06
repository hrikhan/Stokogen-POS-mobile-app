import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../../domain/entities.dart';
import '../bloc/base_cubits.dart';
import '../purchasing_access.dart';

// ---------------------------------------------------------------- formatting

String fmtMoney(BuildContext context, Object? v) {
  final n = double.tryParse('$v') ?? 0;
  final code = currencyCode(context);
  return '${code.isEmpty ? '' : '$code '}${n.toStringAsFixed(2)}';
}

String fmtQty(Object? v, [String unit = '']) {
  final n = double.tryParse('$v') ?? 0;
  final s = n == n.roundToDouble()
      ? n.toStringAsFixed(0)
      : n.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
  return unit.isEmpty ? s : '$s $unit';
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// ------------------------------------------------------------------- widgets

PillTone poTone(PoStatus s) => switch (s) {
  PoStatus.draft => PillTone.neutral,
  PoStatus.ordered => PillTone.info,
  PoStatus.partialReceived => PillTone.warning,
  PoStatus.received => PillTone.success,
  PoStatus.cancelled => PillTone.danger,
};

PillTone payTone(String paymentStatus) => switch (paymentStatus.toUpperCase()) {
  'PAID' => PillTone.success,
  'PARTIAL' || 'PARTIALLY_PAID' => PillTone.warning,
  'UNPAID' => PillTone.danger,
  _ => PillTone.neutral,
};

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    required this.child,
    this.trailing,
  });
  final String? title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => NeuContainer(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  title!,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        child,
      ],
    ),
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow(
    this.label,
    this.value, {
    super.key,
    this.bold = false,
    this.color,
  });
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: AppColors.inkSoft)),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: color ?? AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Tap-to-pick date field (stores `yyyy-MM-dd`).
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.clearable = false,
  });
  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool clearable;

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
      InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: () async {
          final now = DateTime.now();
          final initial = DateTime.tryParse(value ?? '') ?? now;
          final picked = await showDatePicker(
            context: context,
            initialDate: initial,
            firstDate: DateTime(now.year - 5),
            lastDate: DateTime(now.year + 2),
          );
          if (picked != null) onChanged(isoDate(picked));
        },
        child: NeuContainer(
          depth: NeuDepth.inset,
          radius: AppRadius.md,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: [
              const Icon(
                LucideIcons.calendar,
                size: 18,
                color: AppColors.muted,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  value ?? 'Select date',
                  style: TextStyle(
                    color: value == null ? AppColors.muted : AppColors.ink,
                  ),
                ),
              ),
              if (clearable && value != null)
                GestureDetector(
                  onTap: () => onChanged(null),
                  child: const Icon(
                    LucideIcons.x,
                    size: 18,
                    color: AppColors.muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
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
    this.hint = 'Select',
  });
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String hint;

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
      NeuContainer(
        depth: NeuDepth.inset,
        radius: AppRadius.md,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            isExpanded: true,
            value: value,
            hint: Text(hint, style: const TextStyle(color: AppColors.muted)),
            items: items,
            onChanged: onChanged,
            borderRadius: AppRadius.mdAll,
            icon: const Icon(
              LucideIcons.chevronDown,
              size: 18,
              color: AppColors.muted,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Infinite-scroll list with skeleton / empty / error / pull-to-refresh.
class PagedBody<C extends PagedCubit<T>, T> extends StatelessWidget {
  const PagedBody({
    super.key,
    required this.itemBuilder,
    required this.emptyTitle,
    this.emptyMessage,
    this.emptyIcon = LucideIcons.inbox,
    this.header,
    this.bottomPadding = 96,
  });

  final Widget Function(BuildContext, T) itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;
  final Widget? header;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<C, PagedState<T>>(
      builder: (context, s) {
        final cubit = context.read<C>();
        Widget body;
        switch (s.status) {
          case PagedStatus.initial:
          case PagedStatus.loading:
            body = const SkeletonList();
          case PagedStatus.error:
            body = ErrorState(
              message: s.error ?? 'Could not load.',
              onRetry: cubit.load,
            );
          case PagedStatus.empty:
            body = ListView(
              children: [
                SizedBox(
                  height: 320,
                  child: EmptyState(
                    title: emptyTitle,
                    message: emptyMessage,
                    icon: emptyIcon,
                  ),
                ),
              ],
            );
          case PagedStatus.success:
            body = NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.pixels > n.metrics.maxScrollExtent - 240) {
                  cubit.loadMore();
                }
                return false;
              },
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  bottomPadding,
                ),
                itemCount: s.items.length + (s.loadingMore ? 1 : 0),
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (c, i) => i >= s.items.length
                    ? const Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : itemBuilder(c, s.items[i]),
              ),
            );
        }
        return Column(
          children: [
            ?header,
            Expanded(
              child: RefreshIndicator(onRefresh: cubit.refresh, child: body),
            ),
          ],
        );
      },
    );
  }
}

/// Loading / failure shell for LoadCubit pages.
class LoadBody<C extends LoadCubit<T>, T> extends StatelessWidget {
  const LoadBody({super.key, required this.builder});
  final Widget Function(BuildContext, T) builder;

  @override
  Widget build(BuildContext context) => BlocBuilder<C, LoadState<T>>(
    builder: (context, s) {
      if (s.status == LoadStatus.failure) {
        return ErrorState(
          message: s.error ?? 'Could not load.',
          onRetry: context.read<C>().load,
        );
      }
      final d = s.data;
      if (s.status == LoadStatus.loading || d == null) {
        return const SkeletonList(count: 4, itemHeight: 110);
      }
      return RefreshIndicator(
        onRefresh: context.read<C>().reload,
        child: builder(context, d),
      );
    },
  );
}

/// Shows action errors as a snackbar and pops when an action completes.
class OpListener<C extends LoadCubit<T>, T> extends StatelessWidget {
  const OpListener({
    super.key,
    required this.child,
    this.popOnComplete = true,
    this.onComplete,
  });
  final Widget child;
  final bool popOnComplete;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) => BlocListener<C, LoadState<T>>(
    listenWhen: (p, c) =>
        p.actionError != c.actionError || p.completed != c.completed,
    listener: (context, s) {
      if (s.actionError != null) {
        showAppSnack(context, s.actionError!, error: true);
      }
      if (s.completed) {
        onComplete?.call();
        if (popOnComplete && Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        }
      }
    },
    child: child,
  );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Confirm',
  bool danger = false,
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
          child: Text(
            action,
            style: TextStyle(
              color: danger ? AppColors.danger : AppColors.brand,
            ),
          ),
        ),
      ],
    ),
  );
  return ok == true;
}

Future<String?> promptDialog(
  BuildContext context, {
  required String title,
  required String label,
}) async {
  final ctl = TextEditingController();
  final v = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctl,
        autofocus: true,
        decoration: InputDecoration(labelText: label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, ctl.text.trim()),
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
  ctl.dispose();
  return (v == null || v.isEmpty) ? null : v;
}
