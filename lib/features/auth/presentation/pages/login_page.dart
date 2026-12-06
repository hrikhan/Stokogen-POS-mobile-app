import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../shared/design_system/design_system.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/login_cubit.dart';
import '../bloc/password_flow_cubit.dart';
import 'password_flow_page.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LoginCubit>(),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  // Dev convenience: flutter run --dart-define=DEV_EMAIL=.. --dart-define=DEV_PASSWORD=..
  // Debug builds only; values come from the command line, never from source.
  static const _devEmail = String.fromEnvironment('DEV_EMAIL');
  static const _devPassword = String.fromEnvironment('DEV_PASSWORD');

  @override
  void initState() {
    super.initState();
    if (kDebugMode && _devEmail.isNotEmpty) {
      _email.text = _devEmail;
      _password.text = _devPassword;
      WidgetsBinding.instance.addPostFrameCallback((_) => _submit());
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<LoginCubit>().submit(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final expiredMsg = context.select((AuthBloc b) => b.state.message);
    final noticeOk = context.select((AuthBloc b) => b.state.success);

    return BlocListener<LoginCubit, LoginState>(
      listenWhen: (p, c) => p.user != c.user && c.user != null,
      listener: (context, s) {
        HapticFeedback.mediumImpact();
        context.read<AuthBloc>().add(AuthLoggedIn(s.user!));
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: BrandBackground(
          child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const SizedBox(height: AppSpacing.xxxl),
                        const _Hero(),
                        const SizedBox(height: AppSpacing.xxl),
                        Expanded(
                          child: _FormCard(
                            email: _email,
                            password: _password,
                            onSubmit: _submit,
                            notice: expiredMsg,
                            noticeSuccess: noticeOk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandMark(size: 44),
              SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Stokogen',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'RESTAURANT PORTAL',
                    style: TextStyle(
                      color: Color(0xFF9AA0D0),
                      fontSize: 10,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: AppSpacing.xxl),
          Text(
            'Run your restaurant\nsmarter.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              height: 1.15,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: AppSpacing.md),
          Text(
            'POS, kitchen, tables, stock and payments in one place.',
            style: TextStyle(
              color: Color(0xFFC3C6E4),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.email,
    required this.password,
    required this.onSubmit,
    this.notice,
    this.noticeSuccess = false,
  });

  final TextEditingController email;
  final TextEditingController password;
  final VoidCallback onSubmit;
  final String? notice;
  final bool noticeSuccess;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xxl,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      child: BlocBuilder<LoginCubit, LoginState>(
        builder: (context, s) {
          final cubit = context.read<LoginCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Sign in to continue',
                style: TextStyle(color: AppColors.inkSoft),
              ),
              if (notice != null && s.error == null) ...[
                const SizedBox(height: AppSpacing.lg),
                _Banner(
                  notice!,
                  tone: noticeSuccess ? PillTone.success : PillTone.warning,
                ),
              ],
              if (s.error != null) ...[
                const SizedBox(height: AppSpacing.lg),
                _Banner(s.error!, tone: PillTone.danger),
              ],
              const SizedBox(height: AppSpacing.xl),
              NeuTextField(
                controller: email,
                label: 'Email',
                hint: 'you@restaurant.com',
                prefixIcon: LucideIcons.mail,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.lg),
              NeuTextField(
                controller: password,
                label: 'Password',
                hint: 'Your password',
                prefixIcon: LucideIcons.lock,
                obscure: s.obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onSubmit(),
                suffix: IconButton(
                  tooltip: s.obscure ? 'Show password' : 'Hide password',
                  icon: Icon(
                    s.obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                    color: AppColors.muted,
                  ),
                  onPressed: cubit.toggleObscure,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    final ok = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => const PasswordFlowPage(
                          mode: PasswordFlowMode.forgot,
                        ),
                      ),
                    );
                    if (ok == true && context.mounted) {
                      showAppSnack(
                        context,
                        'Password reset. Sign in with your new password.',
                      );
                    }
                  },
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              NeuButton(
                label: 'Sign in',
                icon: LucideIcons.logIn,
                loading: s.loading,
                onPressed: onSubmit,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.text, {required this.tone});
  final String text;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final danger = tone == PillTone.danger;
    final ok = tone == PillTone.success;
    final fg = danger
        ? AppColors.dangerDark
        : (ok ? AppColors.successDark : AppColors.warningDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: danger
            ? AppColors.dangerSoft
            : (ok ? AppColors.successSoft : AppColors.warningSoft),
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          Icon(
            danger
                ? LucideIcons.circleAlert
                : (ok ? LucideIcons.circleCheck : LucideIcons.info),
            size: 18,
            color: fg,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: TextStyle(color: fg, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
