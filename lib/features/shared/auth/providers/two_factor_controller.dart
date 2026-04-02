/// Two-factor authentication controller.
///
/// Manages OTP verification for 2FA-enabled accounts during login.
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

  /// Number of consecutive failed verification attempts this session.
  final int failedAttempts;

  /// Set when the user exceeds [TwoFactorController._kMaxAttempts].
  /// Non-null means the verify button is locked.
  final DateTime? lockedUntil;

  /// Whether the account is currently in brute-force lockout.
  bool get isLockedOut {
    if (lockedUntil == null) return false;
    return DateTime.now().isBefore(lockedUntil!);
  }

  /// Seconds remaining in the lockout period (0 when not locked).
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
  /// Maximum consecutive OTP failures before account is locked out.
  static const _kMaxAttempts = 5;

  /// Duration of the lockout period after exceeding [_kMaxAttempts].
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
  ///
  /// On [_kMaxAttempts] consecutive failures the pending-email gate is
  /// cleared, which causes GoRouter to redirect back to /admin/login.
  Future<bool> verifyOtp() async {
    if (!state.canVerify) return false;

    // ── Development bypass (debug builds only) ────────────────────────────
    // Stripped out entirely by the compiler in release/profile mode.
    // kDebugMode is a compile-time constant — dead code elimination ensures
    // this block cannot exist in a release build.
    if (kDebugMode &&
        state.email == 'admin@tarumt.edu' &&
        state.otpCode == '123456') {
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
      _handleFailedAttempt(e.message);
      return false;
    } catch (_) {
      _handleFailedAttempt('Verification failed. Please try again.');
      return false;
    }
  }

  /// Handles a failed OTP attempt.
  ///
  /// Increments the counter. On the 5th failure, clears the pending-2FA
  /// gate after a short delay so the router redirects to /admin/login.
  void _handleFailedAttempt(String rawMessage) {
    final newCount = state.failedAttempts + 1;
    final remaining = _kMaxAttempts - newCount;

    if (newCount >= _kMaxAttempts) {
      // Lock out: show a message, then redirect to login after 2 seconds.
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

  /// After [_kMaxAttempts] failures, wait 2 s then clear the pending-email
  /// gate. GoRouter sees pendingEmail == null + isLoggedIn == false and
  /// navigates to /admin/login automatically.
  void _startLockoutRedirect() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer(const Duration(seconds: 2), () {
      // Clear the 2FA gate — router handles the redirect.
      ref.read(pendingTwoFactorEmailProvider.notifier).set(null);
    });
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
