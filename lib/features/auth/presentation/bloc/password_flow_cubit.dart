import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/usecases/password_usecases.dart';

enum PasswordFlowMode { change, forgot }

/// start = send-code screen (change) / email entry (forgot).
enum PasswordStep { start, otp, newPassword, done }

class PasswordFlowState extends Equatable {
  const PasswordFlowState({
    this.step = PasswordStep.start,
    this.loading = false,
    this.error,
    this.email = '',
    this.verificationToken,
    this.resendIn = 0,
  });

  final PasswordStep step;
  final bool loading;
  final String? error;
  final String email;
  final String? verificationToken;

  /// Seconds until a new code may be requested.
  final int resendIn;

  PasswordFlowState copyWith({
    PasswordStep? step,
    bool? loading,
    String? error,
    bool clearError = false,
    String? email,
    String? verificationToken,
    int? resendIn,
  }) => PasswordFlowState(
    step: step ?? this.step,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    email: email ?? this.email,
    verificationToken: verificationToken ?? this.verificationToken,
    resendIn: resendIn ?? this.resendIn,
  );

  @override
  List<Object?> get props => [
    step,
    loading,
    error,
    email,
    verificationToken,
    resendIn,
  ];
}

/// One cubit for both flows; [mode] picks the endpoints.
class PasswordFlowCubit extends Cubit<PasswordFlowState> {
  PasswordFlowCubit({
    required this.mode,
    required RequestChangeOtpUseCase requestChangeOtp,
    required VerifyChangeOtpUseCase verifyChangeOtp,
    required ChangePasswordUseCase changePassword,
    required RequestResetOtpUseCase requestResetOtp,
    required VerifyResetOtpUseCase verifyResetOtp,
    required ConfirmResetUseCase confirmReset,
    this.resendCooldown = 60,
  }) : _requestChange = requestChangeOtp,
       _verifyChange = verifyChangeOtp,
       _change = changePassword,
       _requestReset = requestResetOtp,
       _verifyReset = verifyResetOtp,
       _confirmReset = confirmReset,
       super(const PasswordFlowState());

  final PasswordFlowMode mode;
  final int resendCooldown;
  final RequestChangeOtpUseCase _requestChange;
  final VerifyChangeOtpUseCase _verifyChange;
  final ChangePasswordUseCase _change;
  final RequestResetOtpUseCase _requestReset;
  final VerifyResetOtpUseCase _verifyReset;
  final ConfirmResetUseCase _confirmReset;

  Timer? _timer;

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Step 1 (and "resend"): ask the server to email a code.
  Future<void> sendCode({String? email}) async {
    if (state.loading) return;
    final addr = (email ?? state.email).trim();
    if (mode == PasswordFlowMode.forgot && !_emailRe.hasMatch(addr)) {
      emit(state.copyWith(error: 'Enter a valid email address.'));
      return;
    }
    emit(state.copyWith(loading: true, clearError: true, email: addr));
    final Either<Failure, Unit> r = mode == PasswordFlowMode.change
        ? await _requestChange()
        : await _requestReset(addr);
    r.fold((f) => emit(state.copyWith(loading: false, error: f.message)), (_) {
      emit(
        state.copyWith(
          loading: false,
          step: PasswordStep.otp,
          resendIn: resendCooldown,
        ),
      );
      _startTimer();
    });
  }

  Future<void> verifyOtp(String otp) async {
    if (state.loading) return;
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      emit(state.copyWith(error: 'Enter the 6-digit code.'));
      return;
    }
    emit(state.copyWith(loading: true, clearError: true));
    final Either<Failure, String> r = mode == PasswordFlowMode.change
        ? await _verifyChange(otp)
        : await _verifyReset(email: state.email, otp: otp);
    r.fold((f) => emit(state.copyWith(loading: false, error: f.message)), (
      token,
    ) {
      _timer?.cancel();
      emit(
        state.copyWith(
          loading: false,
          step: PasswordStep.newPassword,
          verificationToken: token,
          resendIn: 0,
        ),
      );
    });
  }

  /// Client-side checks only; the server enforces the full password policy.
  static String? validatePassword(String pw, String confirm) {
    if (pw.length < 8) return 'Use at least 8 characters.';
    if (RegExp(r'^\d+$').hasMatch(pw)) return 'Password cannot be only digits.';
    if (pw != confirm) return 'Passwords do not match.';
    return null;
  }

  Future<void> submitPassword(String pw, String confirm) async {
    if (state.loading) return;
    final err = validatePassword(pw, confirm);
    if (err != null) {
      emit(state.copyWith(error: err));
      return;
    }
    emit(state.copyWith(loading: true, clearError: true));
    final token = state.verificationToken ?? '';
    final Either<Failure, Unit> r = mode == PasswordFlowMode.change
        ? await _change(
            verificationToken: token,
            newPassword: pw,
            confirm: confirm,
          )
        : await _confirmReset(
            email: state.email,
            verificationToken: token,
            newPassword: pw,
            confirm: confirm,
          );
    r.fold(
      (f) => emit(state.copyWith(loading: false, error: f.message)),
      (_) => emit(state.copyWith(loading: false, step: PasswordStep.done)),
    );
  }

  void backToStart() {
    _timer?.cancel();
    emit(PasswordFlowState(email: state.email));
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (state.resendIn <= 1) {
        t.cancel();
        emit(state.copyWith(resendIn: 0));
      } else {
        emit(state.copyWith(resendIn: state.resendIn - 1));
      }
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
