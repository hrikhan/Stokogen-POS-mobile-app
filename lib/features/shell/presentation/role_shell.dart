import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/navigation/destination_pages.dart';
import '../../../core/navigation/destinations.dart';
import '../../../core/realtime/realtime_service.dart';
import '../../../shared/design_system/design_system.dart';
import '../../../shared/widgets/neu_bottom_nav.dart';
import '../../auth/domain/entities/user.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../branch/presentation/branch_cubit.dart';
import '../../superadmin_platform/presentation/bloc/live_announcements_cubit.dart';
import '../../superadmin_platform/presentation/widgets/announcement_banner.dart';
import 'more_page.dart';
import 'status_banners.dart';

/// Role-aware bottom navigation. Loads branches, connects the WebSocket for
/// the selected branch (for allowed roles) and manages app lifecycle.
class RoleShell extends StatefulWidget {
  const RoleShell({super.key});

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> with WidgetsBindingObserver {
  int _index = 0;
  final Set<int> _visited = {0};
  late final User _user = context.read<AuthBloc>().state.user!;
  late final RealtimeService _rt = sl<RealtimeService>();
  String? _connectedBranch;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sl<LiveAnnouncementsCubit>().load();
    if (canListBranches(_user.role)) {
      context.read<BranchCubit>().load(preferredId: _user.branchId);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rt.disconnect();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (!canUseRealtime(_user.role)) return;
    if (s == AppLifecycleState.paused) _rt.pause();
    if (s == AppLifecycleState.resumed) _rt.resume();
  }

  void _syncSocket(BranchState b) {
    if (!canUseRealtime(_user.role)) return;
    final id = b.selected?.id;
    if (id != null && id != _connectedBranch) {
      _connectedBranch = id;
      _rt.connect(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = destinationsFor(_user.role);
    final branch = context.watch<BranchCubit>().state;
    _syncSocket(branch);

    final needsBranch = canListBranches(_user.role);
    final Widget body;
    if (needsBranch && branch.status == BranchStatus.loading ||
        branch.status == BranchStatus.initial && needsBranch) {
      body = const Scaffold(body: SkeletonList());
    } else if (needsBranch && branch.status == BranchStatus.error) {
      body = Scaffold(
        body: ErrorState(
          message: branch.error ?? 'Could not load branches.',
          onRetry: () =>
              context.read<BranchCubit>().load(preferredId: _user.branchId),
        ),
      );
    } else if (needsBranch &&
        branch.status == BranchStatus.empty &&
        _user.role != UserRole.superAdmin) {
      body = const Scaffold(
        body: EmptyState(
          title: 'No branch yet',
          message: 'Ask your administrator to create or assign a branch.',
        ),
      );
    } else {
      // Key by branch so every tab rebuilds & refetches when the branch changes.
      body = KeyedSubtree(
        key: ValueKey(branch.selected?.id),
        child: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < tabs.length; i++)
              if (!_visited.contains(i))
                const SizedBox.shrink()
              else if (tabs[i] == AppDestination.more)
                const MorePage()
              else
                buildDestination(context, tabs[i]),
          ],
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          const StatusBanners(),
          const AnnouncementBanner(),
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: NeuBottomNav(
        index: _index,
        items: [for (final d in tabs) NavItem(d.label, d.icon)],
        onTap: (i) => setState(() {
          _index = i;
          _visited.add(i);
        }),
      ),
    );
  }
}
