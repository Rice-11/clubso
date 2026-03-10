/// Reset password screen — shown after OTP recovery is verified.
///
/// The user arrives here already in a recovery session.
/// They enter a new password, updateUser() is called, then signed out → login.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/services/services.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../repositories/auth_repository.dart';

// ─────────────────────────────────────────────────────────────────────────────
// State & Controller
// ─────────────────────────────────────────────────────────────────────────────

class _ResetState {
  const _ResetState({
    this.password = '',
    this.confirmPassword = '',
    this.isPasswordVisible = false,
    this.isConfirmVisible = false,
    this.isLoading = false,
    this.errorMessage,
  });

  final String password;
  final String confirmPassword;
  final bool isPasswordVisible;
  final bool isConfirmVisible;
  final bool isLoading;
  final String? errorMessage;

  bool get isPasswordValid =>
      password.length >= 8 &&
      RegExp(r'[A-Z]').hasMatch(password) &&
      RegExp(r'[a-z]').hasMatch(password) &&
      RegExp(r'[0-9]').hasMatch(password) &&
      RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\\/~`]').hasMatch(password);
  bool get passwordsMatch => password == confirmPassword;
  bool get canSubmit => isPasswordValid && passwordsMatch && !isLoading;

  _ResetState copyWith({
    String? password,
    String? confirmPassword,
    bool? isPasswordVisible,
    bool? isConfirmVisible,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return _ResetState(
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      isPasswordVisible: isPasswordVisible ?? this.isPasswordVisible,
      isConfirmVisible: isConfirmVisible ?? this.isConfirmVisible,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final _resetPasswordProvider =
    NotifierProvider.autoDispose<_ResetController, _ResetState>(
      _ResetController.new,
    );

class _ResetController extends Notifier<_ResetState> {
  AuthRepository get _repo => AuthRepository.instance;

  @override
  _ResetState build() => const _ResetState();

  void setPassword(String v) =>
      state = state.copyWith(password: v, clearError: true);

  void setConfirm(String v) =>
      state = state.copyWith(confirmPassword: v, clearError: true);

  void togglePassword() =>
      state = state.copyWith(isPasswordVisible: !state.isPasswordVisible);

  void toggleConfirm() =>
      state = state.copyWith(isConfirmVisible: !state.isConfirmVisible);

  Future<bool> save() async {
    if (!state.canSubmit) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.updateUser(
        password: state.password,
        data: {'pending_password_reset': null},
      );
      await SupabaseService.signOut();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      final isSame =
          msg.contains('same password') ||
          msg.contains('different from') ||
          msg.contains('password update failed') ||
          msg.contains('new password should be');
      state = state.copyWith(
        isLoading: false,
        errorMessage: isSame
            ? 'New password cannot be the same as your current password.'
            : 'Failed to update password. Please try again.',
      );
      return false;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_resetPasswordProvider);
    final ctrl = ref.read(_resetPasswordProvider.notifier);
    final height = MediaQuery.of(context).size.height;

    ref.listen(_resetPasswordProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        // No back button — user must complete or abandon the recovery session.
        automaticallyImplyLeading: false,
        title: const Text(
          'Reset Password',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: height * 0.17),
            const Text(
              'New password',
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
                  TextSpan(text: 'Something '),
                  TextSpan(
                    text: 'secure',
                    style: TextStyle(color: AppColors.brand),
                  ),
                  TextSpan(text: ' — make it count.'),
                ],
              ),
            ),
            SizedBox(height: height * 0.09),

            // New password field
            _RegField(
              controller: _passwordCtrl,
              hint: 'New Password',
              obscureText: !state.isPasswordVisible,
              textInputAction: TextInputAction.next,
              onChanged: ctrl.setPassword,
              suffixIcon: IconButton(
                icon: Icon(
                  state.isPasswordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.greyDark,
                  size: 20,
                ),
                onPressed: ctrl.togglePassword,
              ),
            ),
            const SizedBox(height: 12),

            // Confirm password field
            _RegField(
              controller: _confirmCtrl,
              hint: 'Confirm Password',
              obscureText: !state.isConfirmVisible,
              textInputAction: TextInputAction.done,
              onChanged: ctrl.setConfirm,
              onSubmitted: (_) async {
                if (state.canSubmit) {
                  final ok = await ctrl.save();
                  if (ok && mounted) _done();
                }
              },
              suffixIcon: state.isLoading
                  ? const _LoadingIcon()
                  : IconButton(
                      icon: const Icon(
                        Icons.arrow_forward,
                        color: AppColors.brand,
                        size: 20,
                      ),
                      onPressed: state.canSubmit
                          ? () async {
                              final ok = await ctrl.save();
                              if (ok && mounted) _done();
                            }
                          : null,
                    ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  void _done() {
    AppToast.showSuccess(context, 'Password updated! Please sign in.');
    context.goNamed(RouteNames.login);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared field widgets
// ─────────────────────────────────────────────────────────────────────────────

class _RegField extends StatelessWidget {
  const _RegField({
    required this.controller,
    required this.hint,
    this.obscureText = false,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey, width: 1.5),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        textInputAction: textInputAction,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: const TextStyle(fontSize: 15, color: AppColors.black),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 14, color: AppColors.greyDark),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          suffixIcon: suffixIcon,
        ),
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
