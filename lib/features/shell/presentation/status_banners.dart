import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../shared/design_system/design_system.dart';
import '../../auth/domain/entities/user.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';

/// Subscription + offline banners shown above every role tab.
class StatusBanners extends StatefulWidget {
  const StatusBanners({super.key});

  @override
  State<StatusBanners> createState() => _StatusBannersState();
}

class _StatusBannersState extends State<StatusBanners> {
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    Connectivity().checkConnectivity().then(_set);
    _sub = Connectivity().onConnectivityChanged.listen(_set);
  }

  void _set(List<ConnectivityResult> r) {
    final off = r.isEmpty || r.every((e) => e == ConnectivityResult.none);
    if (mounted && off != _offline) setState(() => _offline = off);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sub = context.select((AuthBloc b) => b.state.user?.subscription);
    final banners = <Widget>[
      if (_offline)
        const _Banner(
          icon: LucideIcons.wifiOff,
          text: 'You are offline. Actions need an internet connection.',
          danger: true,
        ),
      if (sub != null && sub.status == SubscriptionStatus.grace)
        _Banner(
          icon: LucideIcons.clockAlert,
          text:
              'Your subscription has ended. Renew within ${sub.daysLeft ?? 0} days.',
        ),
      if (sub != null && sub.status == SubscriptionStatus.expired)
        const _Banner(
          icon: LucideIcons.lock,
          text: 'Read-only. Renew the subscription to make changes.',
          danger: true,
        ),
      if (sub != null && sub.status == SubscriptionStatus.suspended)
        _Banner(
          icon: LucideIcons.ban,
          text:
              'Account suspended${sub.suspensionReason == null ? '' : ': ${sub.suspensionReason}'}. Read-only.',
          danger: true,
        ),
    ];
    if (banners.isEmpty) return const SizedBox.shrink();
    return SafeArea(bottom: false, child: Column(children: banners));
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text, this.danger = false});
  final IconData icon;
  final String text;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.dangerDark : AppColors.warningDark;
    return Container(
      width: double.infinity,
      color: danger ? AppColors.dangerSoft : AppColors.warningSoft,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: fg,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
