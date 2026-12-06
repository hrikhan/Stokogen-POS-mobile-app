import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../cubit/report_cubit.dart';
import 'range_chips.dart';

/// Shared chrome for a ranged report: range chips, pull-to-refresh, skeleton,
/// empty and error states. [builder] produces the body for loaded data.
class ReportBody<T> extends StatelessWidget {
  const ReportBody({
    super.key,
    required this.builder,
    this.showToday = true,
    this.emptyMessage,
  });

  final List<Widget> Function(BuildContext context, T data) builder;
  final bool showToday;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReportCubit<T>>();
    return BlocBuilder<ReportCubit<T>, ReportState<T>>(
      builder: (context, s) {
        final chips = Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: RangeChips(
            range: s.range,
            showToday: showToday,
            onChanged: cubit.setRange,
          ),
        );

        Widget content;
        switch (s.status) {
          case ReportStatus.initial:
          case ReportStatus.loading:
            content = const Expanded(
              child: SkeletonList(count: 5, itemHeight: 96),
            );
          case ReportStatus.error:
            content = Expanded(
              child: ErrorState(
                message: s.error ?? 'Could not load the report.',
                onRetry: cubit.load,
              ),
            );
          case ReportStatus.empty:
            content = Expanded(
              child: RefreshIndicator(
                onRefresh: cubit.load,
                child: ListView(
                  children: [
                    SizedBox(
                      height: 360,
                      child: EmptyState(
                        icon: LucideIcons.chartNoAxesColumn,
                        title: 'No data for this period',
                        message: emptyMessage ?? 'Try a wider date range.',
                      ),
                    ),
                  ],
                ),
              ),
            );
          case ReportStatus.success:
            content = Expanded(
              child: RefreshIndicator(
                onRefresh: cubit.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  children: [
                    if (s.refreshing)
                      const LinearProgressIndicator(minHeight: 2),
                    if (s.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Text(
                          s.error!,
                          style: const TextStyle(color: AppColors.dangerDark),
                        ),
                      ),
                    ...builder(context, s.data as T),
                  ],
                ),
              ),
            );
        }
        return Column(children: [chips, content]);
      },
    );
  }
}
