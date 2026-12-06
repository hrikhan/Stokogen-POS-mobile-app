import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../bloc/paged_list_cubit.dart';

/// Standard admin list screen: app bar, optional search, skeleton / empty /
/// error states, pull-to-refresh, infinite scroll, feedback snackbars and FAB.
class PagedScaffold<T> extends StatefulWidget {
  const PagedScaffold({
    super.key,
    required this.title,
    required this.cubit,
    required this.itemBuilder,
    required this.emptyTitle,
    this.emptyMessage,
    this.emptyIcon = LucideIcons.inbox,
    this.onAdd,
    this.addLabel = 'Add',
    this.searchable = true,
    this.actions = const [],
    this.header,
  });

  final String title;
  final PagedListCubit<T> cubit;
  final Widget Function(BuildContext, T) itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;
  final IconData emptyIcon;
  final VoidCallback? onAdd;
  final String addLabel;
  final bool searchable;
  final List<Widget> actions;
  final Widget? header;

  @override
  State<PagedScaffold<T>> createState() => _PagedScaffoldState<T>();
}

class _PagedScaffoldState<T> extends State<PagedScaffold<T>> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    widget.cubit.load();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        widget.cubit.loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => widget.cubit.setSearch(q),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PagedListCubit<T>, PagedState<T>>(
      bloc: widget.cubit,
      listenWhen: (p, c) => p.feedback != c.feedback && c.feedback != null,
      listener: (context, s) => showAppSnack(
        context,
        s.feedback!.message,
        error: s.feedback!.isError,
      ),
      child: Scaffold(
        appBar: AppBar(title: Text(widget.title), actions: widget.actions),
        floatingActionButton: widget.onAdd == null
            ? null
            : FloatingActionButton.extended(
                onPressed: widget.onAdd,
                backgroundColor: AppColors.brand,
                foregroundColor: Colors.white,
                icon: const Icon(LucideIcons.plus),
                label: Text(widget.addLabel),
              ),
        body: Column(
          children: [
            if (widget.searchable)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: NeuTextField(
                  controller: _search,
                  hint: 'Search',
                  prefixIcon: LucideIcons.search,
                  onChanged: _onSearch,
                ),
              ),
            if (widget.header != null) widget.header!,
            Expanded(
              child: BlocBuilder<PagedListCubit<T>, PagedState<T>>(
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
                        onRefresh: () => widget.cubit.load(refresh: true),
                        child: LayoutBuilder(
                          builder: (context, c) => ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height: c.maxHeight,
                                child: EmptyState(
                                  icon: widget.emptyIcon,
                                  title:
                                      s.search.isNotEmpty ||
                                          s.filters.isNotEmpty
                                      ? 'No results'
                                      : widget.emptyTitle,
                                  message:
                                      s.search.isNotEmpty ||
                                          s.filters.isNotEmpty
                                      ? 'Try a different search or filter.'
                                      : widget.emptyMessage,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    case PagedStatus.success:
                      return Stack(
                        children: [
                          RefreshIndicator(
                            onRefresh: () => widget.cubit.load(refresh: true),
                            child: ListView.separated(
                              controller: _scroll,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.sm,
                                AppSpacing.lg,
                                96,
                              ),
                              itemCount:
                                  s.items.length + (s.loadingMore ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.md),
                              itemBuilder: (context, i) => i >= s.items.length
                                  ? const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(AppSpacing.lg),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                        ),
                                      ),
                                    )
                                  : widget.itemBuilder(context, s.items[i]),
                            ),
                          ),
                          if (s.mutating)
                            const LinearProgressIndicator(minHeight: 3),
                        ],
                      );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared card shell for list rows.
class AdminCard extends StatelessWidget {
  const AdminCard({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: AppRadius.lgAll,
    onTap: onTap,
    child: NeuContainer(
      depth: NeuDepth.raisedSm,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: child,
    ),
  );
}
