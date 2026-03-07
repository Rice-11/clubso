/// Forgot password screen — OTP-based password recovery.
///
/// Uses signInWithOtp to send a 6-digit code (works with any SMTP including
/// Gmail), then verifies with OtpType.recovery so Supabase emits
/// AuthChangeEvent.passwordRecovery — NOT signedIn. The router intercepts
/// that event and redirects to /reset-password instead of home.
///
/// Spec rule C7: never reveal whether the email is registered.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OtpType;

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../repositories/auth_repository.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

enum _Step { email, otp }

class _ForgotState {
  const _ForgotState({
    this.step = _Step.email,
    this.email = '',
    this.otp = '',
    this.isLoading = false,
    this.errorMessage,
    this.resendCooldown = 0,
  });

  final _Step step;
  final String email;
  final String otp;
  final bool isLoading;
  final String? errorMessage;
  final int resendCooldown;

  bool get isEmailValid =>
      RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(email);

  _ForgotState copyWith({
    _Step? step,
    String? email,
    String? otp,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    int? resendCooldown,
  }) {
    return _ForgotState(
      step: step ?? this.step,
      email: email ?? this.email,
      otp: otp ?? this.otp,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      resendCooldown: resendCooldown ?? this.resendCooldown,
    );
  }
}

// ─────────────────────────────────────────
// Controller
// ─────────────────────────────────────────

final _forgotPasswordProvider =
    NotifierProvider.autoDispose<_ForgotController, _ForgotState>(
  _ForgotController.new,
);

class _ForgotController extends Notifier<_ForgotState> {
  AuthRepository get _repo => AuthRepository.instance;

  @override
  _ForgotState build() => const _ForgotState();

  void setEmail(String v) =>
      state = state.copyWith(email: v.trim(), clearError: true);

  void setOtp(String v) => state = state.copyWith(otp: v, clearError: true);

  // Step 1 — send OTP code via email
  Future<void> sendOtp() async {
    if (!state.isEmailValid || state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.signInWithOtp(
        email: state.email,
        shouldCreateUser: false, // don't create an account if it doesn't exist
      );
    } catch (_) {
      // C7: swallow — always advance to OTP step regardless
    } finally {
      // Always show OTP step even on error (C7: don't reveal if email exists)
      state = state.copyWith(
        isLoading: false,
        step: _Step.otp,
        resendCooldown: 60,
      );
      _startCooldown();
    }
  }

  // Resend from OTP step
  Future<void> resendOtp() async {
    if (state.resendCooldown > 0 || state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.signInWithOtp(
          email: state.email, shouldCreateUser: false);
    } catch (_) {
      // ignore
    } finally {
      state = state.copyWith(isLoading: false, resendCooldown: 60);
      _startCooldown();
    }
  }

  // Step 2 — verify OTP with type=recovery
  //
  // OtpType.recovery makes Supabase emit AuthChangeEvent.passwordRecovery
  // (not signedIn), so the router redirects to /reset-password.
  //
  // We also stamp pending_password_reset:true in metadata immediately after.
  // If the user kills the app before changing their password, the router reads
  // this flag on restart and forces them back to /reset-password instead of
  // logging them in normally.
  Future<void> verifyOtp() async {
    if (state.otp.length != 6 || state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.verifyOtp(
        email: state.email,
        token: state.otp,
        type: OtpType.recovery,
      );
      // Stamp the flag — non-critical, best-effort.
      try {
        await _repo.updateUser(data: {'pending_password_reset': true});
      } catch (_) {}
      // Router will redirect to /reset-password via the passwordRecovery event
      // (or the metadata flag on next startup).
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Invalid or expired code. Please try again.',
      );
    }
  }

  void _startCooldown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!ref.mounted) return false;
      final remaining = state.resendCooldown - 1;
      state = state.copyWith(resendCooldown: remaining < 0 ? 0 : remaining);
      return remaining > 0;
    });
  }
}

// ─────────────────────────────────────────
// Screen
// ─────────────────────────────────────────

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  // Explicit controller so the OTP field always starts empty, regardless of
  // what the OS keyboard autofill tries to insert when the field gains focus.
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Clear the OTP controller the moment we transition to the OTP step so
    // any keyboard suggestion that fires on autofocus is overridden.
    ref.listen<_ForgotState>(_forgotPasswordProvider, (prev, next) {
      if ((prev?.step ?? _Step.email) != _Step.otp &&
          next.step == _Step.otp) {
        _otpController.clear();
      }
      if (next.errorMessage != null && next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final state = ref.watch(_forgotPasswordProvider);
    final ctrl = ref.read(_forgotPasswordProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          state.step == _Step.email ? 'Forgot Password' : 'Enter Code',
        ),
        leading: BackButton(
          onPressed: () {
            if (state.step == _Step.otp) {
              _otpController.clear();
              ref.invalidate(_forgotPasswordProvider);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              state.step == _Step.email
                  ? Icons.lock_reset_outlined
                  : Icons.mark_email_unread_outlined,
              size: 64,
              color: AppColors.brand,
            ),
            const SizedBox(height: 24),
            Text(
              state.step == _Step.email
                  ? 'Reset your password'
                  : 'Check your email',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              state.step == _Step.email
                  ? "Enter your email and we'll send a 6-digit reset code."
                  : 'A 6-digit code was sent to ${state.email}. Enter it below.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: AppColors.greyDark),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            if (state.step == _Step.email) ...[
              TextField(
                onChanged: ctrl.setEmail,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => ctrl.sendOtp(),
                decoration: InputDecoration(
                  labelText: 'University Email',
                  hintText: 'your.email@university.edu',
                  prefixIcon: const Icon(Icons.email_outlined),
                  errorText: state.email.isNotEmpty && !state.isEmailValid
                      ? 'Enter a valid email address'
                      : null,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: state.isEmailValid && !state.isLoading
                    ? ctrl.sendOtp
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: state.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Send Code',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ] else ...[
              TextField(
                controller: _otpController,
                onChanged: ctrl.setOtp,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 8,
                ),
                decoration: InputDecoration(
                  hintText: '000000',
                  counterText: '',
                  hintStyle: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.greyDark.withValues(alpha: 0.3),
                    letterSpacing: 8,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: state.otp.length == 6 && !state.isLoading
                    ? ctrl.verifyOtp
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: state.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Verify Code',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: state.resendCooldown == 0 && !state.isLoading
                    ? ctrl.resendOtp
                    : null,
                child: Text(
                  state.resendCooldown > 0
                      ? 'Resend code in ${state.resendCooldown}s'
                      : 'Resend code',
                  style: TextStyle(
                    color: state.resendCooldown > 0
                        ? AppColors.greyDark
                        : AppColors.brand,
                  ),
                ),
              ),
            ],

          ],
        ),
      ),
    );
  }
}
