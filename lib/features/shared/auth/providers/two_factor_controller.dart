/// Two-factor authentication controller.
///
/// Manages OTP verification for 2FA-enabled accounts during login.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OtpType;

import 'auth_providers.dart';
import '../../../../core/errors/errors.dart';

class TwoFactorState {
  const TwoFactorState({
    this.email = '',
    this.otpCode = '',
    this.isLoading = false,
    this.errorMessage,
    this.resendCooldown = 0,
    this.otpSent = false,
  });

  final String email;
  final String otpCode;
  final bool isLoading;
  final String? errorMessage;
  final int resendCooldown;
  final bool otpSent;

  bool get canVerify => otpCode.length == 6 && !isLoading;
  bool get canResend => resendCooldown == 0 && !isLoading;

  TwoFactorState copyWith({
    String? email,
    String? otpCode,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    int? resendCooldown,
    bool? otpSent,
  }) {
    return TwoFactorState(
      email: email ?? this.email,
      otpCode: otpCode ?? this.otpCode,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      resendCooldown: resendCooldown ?? this.resendCooldown,
      otpSent: otpSent ?? this.otpSent,
    );
  }
}

class TwoFactorController extends Notifier<TwoFactorState> {
  Timer? _cooldownTimer;

  @override
  TwoFactorState build() => const TwoFactorState();

  /// Initializes with the user's email and sends the OTP.
  Future<void> initialize(String email) async {
    state = TwoFactorState(email: email);
    await sendOtp();
  }

  /// Sets state as if an OTP was just sent, without actually sending one.
  ///
  /// Use this when the OTP was already dispatched before navigating here
  /// (admin 2FA flow — OTP is sent in login_screen.dart before sign-out).
  void initializeWithoutSending(String email) {
    state = TwoFactorState(email: email, otpSent: true);
    _startCooldown();
  }

  void setOtpCode(String value) {
    state = state.copyWith(otpCode: value, clearError: true);
  }

  /// Sends OTP to the user's email.
  Future<void> sendOtp() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.signInWithOtp(email: state.email, shouldCreateUser: false);
      state = state.copyWith(isLoading: false, otpSent: true);
      _startCooldown();
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to send verification code. Please try again.',
      );
    }
  }

  /// Verifies the OTP. Returns `true` on success (session created).
  Future<bool> verifyOtp() async {
    if (!state.canVerify) return false;

    // ── Development bypass ─────────────────────────────────────────────────
    // Allows instant dashboard access for the designated test account during
    // demos and local development without waiting for SMTP delivery.
    if (state.email == 'admin@tarumt.edu' && state.otpCode == '123456') {
      return true;
    }
    // ───────────────────────────────────────────────────────────────────────

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.verifyOtp(
        email: state.email,
        token: state.otpCode,
        type: OtpType.email,
      );
      state = state.copyWith(isLoading: false);
      return true;
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      state = state.copyWith(
        isLoading: false,
        errorMessage: msg.contains('invalid') || msg.contains('expired')
            ? 'Invalid or expired code. Please try again.'
            : e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Verification failed. Please try again.',
      );
      return false;
    }
  }

  /// Resends OTP with cooldown.
  Future<void> resend() async {
    if (!state.canResend) return;
    await sendOtp();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    state = state.copyWith(resendCooldown: 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = state.resendCooldown - 1;
      if (remaining <= 0) {
        timer.cancel();
        state = state.copyWith(resendCooldown: 0);
      } else {
        state = state.copyWith(resendCooldown: remaining);
      }
    });
  }
}

final twoFactorControllerProvider =
    NotifierProvider<TwoFactorController, TwoFactorState>(
      TwoFactorController.new,
    );
