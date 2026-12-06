import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../bloc/paged_cubit.dart';

/// Renders a [PagedCubit]: skeleton, empty, error+retry, pull-to-refresh and
/// infinite scroll.
class PagedListView<T, F> extends StatelessWidget {
  const PagedListView({
    super.key,
    required this.itemBuilder,
    required this.emptyTitle,
    this.emptyMessage,
    this.emptyIcon = LucideIcons.inbox,
    this.header,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.xxxl,
    ),
  });

  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;
  final Widget? header;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PagedCubit<T, F>>();
    return BlocBuilder<PagedCubit<T, F>, PagedState<T>>(
      builder: (context, s) {
        final Widget body = switch (s.status) {
          PagedStatus.initial || PagedStatus.loading => const SkeletonList(),
          PagedStatus.error => ErrorState(
            message: s.error ?? 'Could not load.',
            onRetry: cubit.load,
          ),
          PagedStatus.empty => ListView(
            children: [
              SizedBox(
                height: 360,
                child: EmptyState(
                  title: emptyTitle,
                  message: emptyMessage,
                  icon: emptyIcon,
                ),
              ),
            ],
          ),
          PagedStatus.success => NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 400) cubit.loadMore();
              return false;
            },
            child: ListView.separated(
              padding: padding,
              itemCount: s.items.length + (s.loadingMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (c, i) => i >= s.items.length
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    )
                  : itemBuilder(c, s.items[i]),
            ),
          ),
        };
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

/// Horizontal single-select chips (neumorphic inset when selected).
class FilterChips<V> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });
  final List<(String label, V value)> options;
  final V selected;
  final ValueChanged<V> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) {
          final (label, value) = options[i];
          final on = value == selected;
          return Semantics(
            button: true,
            selected: on,
            label: label,
            child: GestureDetector(
              onTap: () => onSelected(value),
              child: NeuContainer(
                depth: on ? NeuDepth.inset : NeuDepth.raisedSm,
                radius: AppRadius.pill,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: on ? AppColors.brandStrong : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Debounced search field used above lists.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.initial = '',
  });
  final String hint;
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _c = TextEditingController(text: widget.initial);
  DateTime _last = DateTime.now();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _changed(String v) {
    final stamp = _last = DateTime.now();
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      if (stamp == _last && mounted) widget.onChanged(v.trim());
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      0,
    ),
    child: NeuTextField(
      controller: _c,
      hint: widget.hint,
      prefixIcon: LucideIcons.search,
      textInputAction: TextInputAction.search,
      onChanged: _changed,
      onSubmitted: (v) => widget.onChanged(v.trim()),
    ),
  );
}
