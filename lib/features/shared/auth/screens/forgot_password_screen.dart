/// Forgot password screen — OTP-based password recovery.
///
/// Step 1: Email → sends OTP via signInWithOtp(shouldCreateUser:false).
/// Step 2: OTP → verifies with OtpType.recovery; router redirects to /reset-password.
///
/// Spec rule C7: never reveal whether the email is registered (always advance
/// to OTP step regardless of whether the email exists).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OtpType;

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../repositories/auth_repository.dart';

// ─────────────────────────────────────────────────────────────────────────────
// State
// ─────────────────────────────────────────────────────────────────────────────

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

// ─────────────────────────────────────────────────────────────────────────────
// Controller
// ─────────────────────────────────────────────────────────────────────────────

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

  // Step 1 — send OTP
  Future<void> sendOtp() async {
    if (!state.isEmailValid || state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.signInWithOtp(
        email: state.email,
        shouldCreateUser: false, // C7: don't create an account
      );
    } catch (_) {
      // C7: swallow — always advance to OTP step regardless
    } finally {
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
      await _repo.signInWithOtp(email: state.email, shouldCreateUser: false);
    } catch (_) {
      // ignore
    } finally {
      state = state.copyWith(isLoading: false, resendCooldown: 60);
      _startCooldown();
    }
  }

  // Step 2 — verify OTP with OtpType.recovery
  Future<void> verifyOtp() async {
    if (state.otp.length != 6 || state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.verifyOtp(
        email: state.email,
        token: state.otp,
        type: OtpType.recovery,
      );
      try {
        await _repo.updateUser(data: {'pending_password_reset': true});
      } catch (_) {}
      // Router will redirect to /reset-password via the passwordRecovery event.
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

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final bool _obscure = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<_ForgotState>(_forgotPasswordProvider, (prev, next) {
      // Clear OTP field when entering the OTP step.
      if ((prev?.step ?? _Step.email) != _Step.otp && next.step == _Step.otp) {
        _otpCtrl.clear();
      }
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final state = ref.watch(_forgotPasswordProvider);
    final ctrl = ref.read(_forgotPasswordProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Forgot Password'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 18, color: AppColors.black),
          onPressed: () {
            if (state.step == _Step.otp) {
              _otpCtrl.clear();
              ref.invalidate(_forgotPasswordProvider);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: state.step == _Step.email
          ? _buildEmailStep(state, ctrl)
          : _buildOtpStep(state, ctrl),
    );
  }

  Widget _buildEmailStep(_ForgotState state, _ForgotController ctrl) {
    final height = MediaQuery.of(context).size.height;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: height * 0.17),
          const Text(
            'Reset your\npassword',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontSize: 14,
                color: AppColors.greyDark,
                height: 1.4,
              ),
              children: [
                TextSpan(text: 'We\'ll send a recovery code to your '),
                TextSpan(
                  text: 'university email.',
                  style: TextStyle(color: AppColors.brand),
                ),
              ],
            ),
          ),
          SizedBox(height: height * 0.09),
          _RegField(
            controller: _emailCtrl,
            hint: 'University Email',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onChanged: ctrl.setEmail,
            onSubmitted: (_) => ctrl.sendOtp(),
            suffixIcon: state.isLoading
                ? const _LoadingIcon()
                : IconButton(
                    icon: const Icon(
                      Icons.arrow_forward,
                      color: AppColors.brand,
                      size: 20,
                    ),
                    onPressed: state.isEmailValid ? ctrl.sendOtp : null,
                  ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildOtpStep(_ForgotState state, _ForgotController ctrl) {
    final height = MediaQuery.of(context).size.height;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: height * 0.17),
          const Text(
            'Check your\ninbox',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.greyDark,
                height: 1.4,
              ),
              children: [
                const TextSpan(text: 'We sent a 6-digit code to '),
                TextSpan(
                  text: state.email,
                  style: const TextStyle(color: AppColors.brand),
                ),
              ],
            ),
          ),
          SizedBox(height: height * 0.09),
          _RegField(
            controller: _otpCtrl,
            hint: 'Recovery Code',
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            obscureText: _obscure,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: ctrl.setOtp,
            onSubmitted: (_) => ctrl.verifyOtp(),
            suffixIcon: state.isLoading
                ? const _LoadingIcon()
                : IconButton(
                    icon: const Icon(
                      Icons.arrow_forward,
                      color: AppColors.brand,
                      size: 20,
                    ),
                    onPressed: state.otp.length == 6 ? ctrl.verifyOtp : null,
                  ),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: state.resendCooldown == 0 && !state.isLoading
                  ? ctrl.resendOtp
                  : null,
              child: Text(
                state.resendCooldown > 0
                    ? 'Resend code in ${state.resendCooldown}s'
                    : 'Resend code',
                style: TextStyle(
                  fontSize: 13,
                  color: state.resendCooldown > 0
                      ? AppColors.greyDark
                      : AppColors.brand,
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared field widgets (mirrors registration_screen.dart)
// ─────────────────────────────────────────────────────────────────────────────

class _RegField extends StatelessWidget {
  const _RegField({
    required this.controller,
    required this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.black, width: 0.5),
    );
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: AppColors.black,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 16,
          color: Color(0xFFADB5BD),
        ),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 15,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.grey, width: 0.5),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

class _LoadingIcon extends StatelessWidget {
  const _LoadingIcon();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(14),
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.brand,
        ),
      ),
    );
  }
}
