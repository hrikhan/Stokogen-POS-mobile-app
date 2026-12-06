import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../bloc/paged_cubit.dart';

/// Pull-to-refresh + infinite scroll list with skeleton / empty / error states.
class PagedListView<T> extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.cubit,
    required this.itemBuilder,
    required this.emptyTitle,
    this.emptyMessage,
    this.emptyIcon = LucideIcons.inbox,
    this.searchHint,
    this.header,
  });

  final PagedCubit<T> cubit;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;

  /// Non-null enables the search field.
  final String? searchHint;
  final Widget? header;

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  final _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        widget.cubit.loadMore();
      }
    });
    if (widget.cubit.state.status == PagedStatus.initial) widget.cubit.load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => widget.cubit.search(q),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.searchHint != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: NeuTextField(
              hint: widget.searchHint,
              prefixIcon: LucideIcons.search,
              onChanged: _onSearch,
            ),
          ),
        if (widget.header != null) widget.header!,
        Expanded(
          child: BlocBuilder<PagedCubit<T>, PagedState<T>>(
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
                          height: 380,
                          child: EmptyState(
                            icon: widget.emptyIcon,
                            title: s.search == null
                                ? widget.emptyTitle
                                : 'No results for "${s.search}"',
                            message: s.search == null
                                ? widget.emptyMessage
                                : 'Try a different search.',
                          ),
                        ),
                      ],
                    ),
                  );
                case PagedStatus.success:
                  return RefreshIndicator(
                    onRefresh: widget.cubit.refresh,
                    child: ListView.separated(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        96,
                      ),
                      itemCount: s.items.length + (s.paginating ? 1 : 0),
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, i) {
                        if (i >= s.items.length) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSpacing.lg),
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                              ),
                            ),
                          );
                        }
                        return widget.itemBuilder(context, s.items[i]);
                      },
                    ),
                  );
              }
            },
          ),
        ),
      ],
    );
  }
}
