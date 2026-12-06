import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/password_flow_cubit.dart';
import '../widgets/otp_input.dart';

/// Three-step password flow shared by "change password" and "forgot password".
/// [forced] = temporary-password gate: no back button, sign-out available.
class PasswordFlowPage extends StatelessWidget {
  const PasswordFlowPage({super.key, required this.mode, this.forced = false});
  final PasswordFlowMode mode;
  final bool forced;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PasswordFlowCubit>(param1: mode),
      child: _FlowView(mode: mode, forced: forced),
    );
  }
}

class _FlowView extends StatefulWidget {
  const _FlowView({required this.mode, required this.forced});
  final PasswordFlowMode mode;
  final bool forced;

  @override
  State<_FlowView> createState() => _FlowViewState();
}

class _FlowViewState extends State<_FlowView> {
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  bool get _isChange => widget.mode == PasswordFlowMode.change;

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _onState(BuildContext context, PasswordFlowState s) {
    if (s.step != PasswordStep.done) return;
    if (_isChange) {
      // Server signed every session out; the router sends the user to login.
      context.read<AuthBloc>().add(const AuthPasswordChanged());
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isChange ? 'Change password' : 'Forgot password';
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: !widget.forced,
        actions: [
          if (widget.forced)
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(LucideIcons.logOut),
              onPressed: () =>
                  context.read<AuthBloc>().add(const AuthLogoutRequested()),
            ),
        ],
      ),
      body: BlocConsumer<PasswordFlowCubit, PasswordFlowState>(
        listener: _onState,
        builder: (context, s) => ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            _Steps(step: s.step),
            const SizedBox(height: AppSpacing.xl),
            if (widget.forced && s.step == PasswordStep.start) ...[
              const _Info(
                icon: LucideIcons.keyRound,
                text:
                    'You are using a temporary password. Set a new one to continue.',
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (s.error != null) ...[
              _Info(
                icon: LucideIcons.circleAlert,
                text: s.error!,
                danger: true,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AnimatedSwitcher(
              duration: AppMotion.transition,
              child: KeyedSubtree(
                key: ValueKey(s.step),
                child: _stepBody(context, s),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBody(BuildContext context, PasswordFlowState s) {
    final cubit = context.read<PasswordFlowCubit>();
    switch (s.step) {
      case PasswordStep.start:
        if (_isChange) {
          return Column(
            children: [
              const Text(
                'We will email a 6-digit code to your account address to confirm it is you.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              NeuButton(
                label: 'Send code',
                icon: LucideIcons.send,
                loading: s.loading,
                onPressed: () => cubit.sendCode(),
              ),
            ],
          );
        }
        return Column(
          children: [
            NeuTextField(
              controller: _email,
              label: 'Email',
              hint: 'you@restaurant.com',
              prefixIcon: LucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onSubmitted: (v) => cubit.sendCode(email: v),
            ),
            const SizedBox(height: AppSpacing.xl),
            NeuButton(
              label: 'Send code',
              icon: LucideIcons.send,
              loading: s.loading,
              onPressed: () => cubit.sendCode(email: _email.text),
            ),
          ],
        );
      case PasswordStep.otp:
        return Column(
          children: [
            Text(
              _isChange
                  ? 'Enter the 6-digit code we emailed you.'
                  : 'If an account exists for ${s.email}, we sent a 6-digit code.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            OtpInput(
              controller: _otp,
              enabled: !s.loading,
              onCompleted: cubit.verifyOtp,
            ),
            const SizedBox(height: AppSpacing.xl),
            NeuButton(
              label: 'Verify code',
              icon: LucideIcons.shieldCheck,
              loading: s.loading,
              onPressed: () => cubit.verifyOtp(_otp.text),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: s.resendIn > 0 || s.loading
                  ? null
                  : () {
                      _otp.clear();
                      cubit.sendCode();
                    },
              child: Text(
                s.resendIn > 0
                    ? 'Resend code in ${s.resendIn}s'
                    : 'Resend code',
              ),
            ),
            const Text(
              'The code is valid for 10 minutes.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        );
      case PasswordStep.newPassword:
        return Column(
          children: [
            NeuTextField(
              controller: _pw,
              label: 'New password',
              hint: 'At least 8 characters',
              prefixIcon: LucideIcons.lock,
              obscure: _obscure,
              textInputAction: TextInputAction.next,
              suffix: IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                  color: AppColors.muted,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            NeuTextField(
              controller: _confirm,
              label: 'Confirm password',
              hint: 'Repeat the password',
              prefixIcon: LucideIcons.lockKeyhole,
              obscure: _obscure,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => cubit.submitPassword(_pw.text, _confirm.text),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Avoid common passwords, digits only, or anything similar to your email.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            NeuButton(
              label: 'Set new password',
              icon: LucideIcons.check,
              loading: s.loading,
              onPressed: () => cubit.submitPassword(_pw.text, _confirm.text),
            ),
          ],
        );
      case PasswordStep.done:
        return const Center(child: CircularProgressIndicator());
    }
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.step});
  final PasswordStep step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Request', 'Verify', 'New password'];
    final idx = switch (step) {
      PasswordStep.start => 0,
      PasswordStep.otp => 1,
      _ => 2,
    };
    return Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: AppMotion.transition,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= idx ? AppColors.brand : AppColors.lineStrong,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: i <= idx ? AppColors.brandStrong : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (i < 2) const SizedBox(width: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.text, this.danger = false});
  final IconData icon;
  final String text;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.dangerDark : AppColors.brandStrong;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: danger ? AppColors.dangerSoft : AppColors.brandSoft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: TextStyle(color: fg, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
