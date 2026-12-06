import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../shared/design_system/design_system.dart';
import '../bloc/auth_bloc.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final failed = context.select(
      (AuthBloc b) => b.state.status == AuthStatus.failure,
    );
    final message = context.select((AuthBloc b) => b.state.message);
    return Scaffold(
      body: BrandBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 72),
              const SizedBox(height: AppSpacing.xl),
              if (!failed)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: Colors.white70,
                  ),
                )
              else ...[
                const Icon(
                  LucideIcons.wifiOff,
                  color: Colors.white70,
                  size: 28,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  message ?? 'Could not connect.',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: AppSpacing.lg),
                NeuButton(
                  label: 'Retry',
                  expand: false,
                  icon: LucideIcons.refreshCw,
                  onPressed: () =>
                      context.read<AuthBloc>().add(const AuthStarted()),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
