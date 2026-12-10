/// Handles sending and checking 6-digit login codes for two-factor authentication.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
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
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  final String email;
  final String otpCode;
  final bool isLoading;
  final String? errorMessage;
  final int resendCooldown;
  final bool otpSent;

  final int failedAttempts;

  /// Time when the user can try again after too many wrong codes.
  final DateTime? lockedUntil;

  bool get isLockedOut {
    if (lockedUntil == null) return false;
    return DateTime.now().isBefore(lockedUntil!);
  }

  int get lockoutRemainingSeconds {
    if (lockedUntil == null) return 0;
    final remaining = lockedUntil!.difference(DateTime.now()).inSeconds;
    return remaining < 0 ? 0 : remaining;
  }

  bool get canVerify => otpCode.length == 6 && !isLoading && !isLockedOut;
  bool get canResend => resendCooldown == 0 && !isLoading;

  TwoFactorState copyWith({
    String? email,
    String? otpCode,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    int? resendCooldown,
    bool? otpSent,
    int? failedAttempts,
    DateTime? lockedUntil,
    bool clearLockout = false,
  }) {
    return TwoFactorState(
      email: email ?? this.email,
      otpCode: otpCode ?? this.otpCode,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      resendCooldown: resendCooldown ?? this.resendCooldown,
      otpSent: otpSent ?? this.otpSent,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: clearLockout ? null : (lockedUntil ?? this.lockedUntil),
    );
  }
}

class TwoFactorController extends Notifier<TwoFactorState> {
  static const _kMaxAttempts = 5;
  static const _kLockoutDuration = Duration(minutes: 5);

  Timer? _cooldownTimer;
  Timer? _lockoutTimer;

  @override
  TwoFactorState build() {
    ref.onDispose(() {
      _cooldownTimer?.cancel();
      _lockoutTimer?.cancel();
    });
    return const TwoFactorState();
  }

  Future<void> initialize(String email) async {
    state = TwoFactorState(email: email);
    await sendOtp();
  }

  /// Marks the code as already sent without sending a new email (used when the login screen already sent it).
  void initializeWithoutSending(String email) {
    state = TwoFactorState(email: email, otpSent: true);
    _startCooldown();
  }

  void setOtpCode(String value) {
    state = state.copyWith(otpCode: value, clearError: true);
  }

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

  /// Checks the 6-digit code. After 5 wrong tries, clears the pending email so the router goes back to login.
  Future<bool> verifyOtp() async {
    if (!state.canVerify) return false;

    // Debug-only shortcut for testing the demo admin account; stripped out in release builds.
    if (kDebugMode &&
        state.email == 'admin@tarumt.edu' &&
        state.otpCode == '123456') {
      return true;
    }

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
      _handleFailedAttempt(e.message);
      return false;
    } catch (_) {
      _handleFailedAttempt('Verification failed. Please try again.');
      return false;
    }
  }

  void _handleFailedAttempt(String rawMessage) {
    final newCount = state.failedAttempts + 1;
    final remaining = _kMaxAttempts - newCount;

    if (newCount >= _kMaxAttempts) {
      final lockUntil = DateTime.now().add(_kLockoutDuration);
      state = state.copyWith(
        isLoading: false,
        failedAttempts: newCount,
        lockedUntil: lockUntil,
        errorMessage:
            'Too many failed attempts. Redirecting to login in 2 seconds…',
      );
      _startLockoutRedirect();
    } else {
      final msg = rawMessage.toLowerCase();
      final displayMsg = msg.contains('invalid') || msg.contains('expired')
          ? 'Invalid or expired code. ${remaining == 1 ? '1 attempt' : '$remaining attempts'} remaining.'
          : rawMessage;
      state = state.copyWith(
        isLoading: false,
        failedAttempts: newCount,
        errorMessage: displayMsg,
      );
    }
  }

  /// Waits 2 seconds so the user can read the error, then clears the pending 2FA email so the router goes back to login.
  void _startLockoutRedirect() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer(const Duration(seconds: 2), () {
      ref.read(pendingTwoFactorEmailProvider.notifier).set(null);
    });
  }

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
