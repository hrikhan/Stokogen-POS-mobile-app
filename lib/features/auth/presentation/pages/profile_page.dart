import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../../../branch/presentation/branch_cubit.dart';
import '../../domain/entities/user.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/profile_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProfileCubit>()..load(),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc b) => b.state.user);
    if (user == null) return const SizedBox.shrink();
    final branch = context.select((BranchCubit b) => b.state.selected);
    final business = context.watch<ProfileCubit>().state;
    final sub = user.subscription;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          NeuContainer(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                const Icon(
                  LucideIcons.circleUser,
                  size: 56,
                  color: AppColors.brand,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  user.email,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                StatusPill(user.role.label, icon: LucideIcons.shieldCheck),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Row(
            icon: LucideIcons.building2,
            label: 'Business',
            value: business ?? '—',
          ),
          _Row(
            icon: LucideIcons.mapPin,
            label: 'Branch',
            value: branch?.name ?? '—',
          ),
          if (sub != null) ...[
            _Row(
              icon: LucideIcons.badgeCheck,
              label: 'Plan',
              value: sub.planName ?? 'No plan',
            ),
            _Row(
              icon: LucideIcons.calendarClock,
              label: 'Subscription',
              value: _subLabel(sub),
              tone: sub.readOnly ? PillTone.danger : PillTone.success,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          NeuButton(
            label: 'Change password',
            icon: LucideIcons.keyRound,
            style: NeuButtonStyle.secondary,
            onPressed: () => context.push('/profile/change-password'),
          ),
          const SizedBox(height: AppSpacing.md),
          NeuButton(
            label: 'Sign out',
            icon: LucideIcons.logOut,
            style: NeuButtonStyle.secondary,
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthLogoutRequested()),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Center(child: _Version()),
        ],
      ),
    );
  }

  static String _subLabel(Subscription s) {
    final name = s.status.name[0].toUpperCase() + s.status.name.substring(1);
    return s.daysLeft == null ? name : '$name · ${s.daysLeft} days left';
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.value,
    this.tone,
  });
  final IconData icon;
  final String label;
  final String value;
  final PillTone? tone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: NeuContainer(
      depth: NeuDepth.raisedSm,
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.brand),
          const SizedBox(width: AppSpacing.md),
          Text(label, style: const TextStyle(color: AppColors.inkSoft)),
          const Spacer(),
          if (tone != null)
            StatusPill(value, tone: tone!)
          else
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Version extends StatelessWidget {
  const _Version();

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo>(
    future: PackageInfo.fromPlatform(),
    builder: (_, snap) => Text(
      snap.hasData
          ? 'StokoGen v${snap.data!.version} (${snap.data!.buildNumber})'
          : 'StokoGen',
      style: const TextStyle(color: AppColors.muted, fontSize: 12),
    ),
  );
}
