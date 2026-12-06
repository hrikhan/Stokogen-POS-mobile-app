import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/design_system/design_system.dart';
import '../bloc/paged_cubit.dart';

/// Generic list for a [PagedCubit]: skeleton, empty, error, pull-to-refresh
/// and infinite scroll. [itemBuilder] receives the whole list so pages can
/// render group headers.
class PagedListView<T> extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.cubit,
    required this.itemBuilder,
    required this.emptyTitle,
    this.emptyMessage,
    this.emptyIcon,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      96,
    ),
  });

  final PagedCubit<T> cubit;
  final Widget Function(BuildContext context, T item, int index, List<T> all)
  itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData? emptyIcon;
  final EdgeInsets padding;

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 240) widget.cubit.loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PagedCubit<T>, PagedState<T>>(
      bloc: widget.cubit,
      builder: (context, s) {
        switch (s.status) {
          case PagedStatus.initial:
          case PagedStatus.loading:
            return const SkeletonList();
          case PagedStatus.error:
            return ErrorState(
              message: s.error ?? 'Could not load.',
              onRetry: widget.cubit.load,
            );
          case PagedStatus.empty:
            return RefreshIndicator(
              onRefresh: widget.cubit.refresh,
              child: ListView(
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.5,
                    child: widget.emptyIcon == null
                        ? EmptyState(
                            title: widget.emptyTitle,
                            message: widget.emptyMessage,
                          )
                        : EmptyState(
                            title: widget.emptyTitle,
                            message: widget.emptyMessage,
                            icon: widget.emptyIcon!,
                          ),
                  ),
                ],
              ),
            );
          case PagedStatus.success:
            return RefreshIndicator(
              onRefresh: widget.cubit.refresh,
              child: ListView.builder(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: widget.padding,
                itemCount: s.items.length + (s.loadingMore ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= s.items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      ),
                    );
                  }
                  return widget.itemBuilder(context, s.items[i], i, s.items);
                },
              ),
            );
        }
      },
    );
  }
}
