/// Reset password screen — shown after the user opens the password-reset deep link.
///
/// The user arrives here already authenticated (recovery session created by
/// supabase_flutter when the deep link was intercepted).
/// They enter a new password, we call updateUser(), then sign out and send
/// them back to login.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/services/services.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../repositories/auth_repository.dart';

// ─────────────────────────────────────────
// State & Controller
// ─────────────────────────────────────────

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

  bool get isPasswordValid => password.length >= 8;
  bool get passwordsMatch => password == confirmPassword;
  bool get canSubmit =>
      isPasswordValid && passwordsMatch && !isLoading;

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

  void togglePasswordVisibility() =>
      state = state.copyWith(isPasswordVisible: !state.isPasswordVisible);

  void toggleConfirmVisibility() =>
      state = state.copyWith(isConfirmVisible: !state.isConfirmVisible);

  Future<bool> savePassword() async {
    if (!state.canSubmit) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      // Update password and clear the pending-reset flag in one call.
      // Setting pending_password_reset to null removes it from metadata.
      await _repo.updateUser(
        password: state.password,
        data: {'pending_password_reset': null},
      );
      // Sign out so the recovery session is cleared; user logs in fresh.
      await SupabaseService.signOut();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      final isSamePassword = msg.contains('same password') ||
          msg.contains('different from') ||
          msg.contains('password update failed') ||
          msg.contains('new password should be');
      state = state.copyWith(
        isLoading: false,
        errorMessage: isSamePassword
            ? 'Your new password cannot be the same as your current password.'
            : 'Failed to update password. Please try again.',
      );
      return false;
    }
  }
}

// ─────────────────────────────────────────
// Screen
// ─────────────────────────────────────────

class ResetPasswordScreen extends ConsumerWidget {
  const ResetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(_resetPasswordProvider);
    final ctrl = ref.read(_resetPasswordProvider.notifier);
    final theme = Theme.of(context);

    ref.listen(_resetPasswordProvider, (prev, next) {
      if (next.errorMessage != null && next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Set New Password'),
        // No back button — user must complete this or it's a dead-end recovery session
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.lock_reset_outlined, size: 64, color: AppColors.brand),
            const SizedBox(height: 24),
            Text(
              'Choose a new password',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Your identity has been verified. Enter a new password for your account.',
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: AppColors.greyDark),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // New password field
            TextField(
              onChanged: ctrl.setPassword,
              obscureText: !state.isPasswordVisible,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'New Password',
                hintText: 'At least 8 characters',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(state.isPasswordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: ctrl.togglePasswordVisibility,
                ),
                errorText: state.password.isNotEmpty && !state.isPasswordValid
                    ? 'Password must be at least 8 characters'
                    : null,
              ),
            ),
            const SizedBox(height: 16),

            // Confirm password field
            TextField(
              onChanged: ctrl.setConfirm,
              obscureText: !state.isConfirmVisible,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) async {
                if (state.canSubmit) {
                  final ok = await ctrl.savePassword();
                  if (ok && context.mounted) {
                    _showSuccessAndGoLogin(context);
                  }
                }
              },
              decoration: InputDecoration(
                labelText: 'Confirm New Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(state.isConfirmVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: ctrl.toggleConfirmVisibility,
                ),
                errorText:
                    state.confirmPassword.isNotEmpty && !state.passwordsMatch
                        ? 'Passwords do not match'
                        : null,
              ),
            ),
            const SizedBox(height: 24),

            // Save button
            FilledButton(
              onPressed: state.canSubmit
                  ? () async {
                      final ok = await ctrl.savePassword();
                      if (ok && context.mounted) {
                        _showSuccessAndGoLogin(context);
                      }
                    }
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
                      'Save New Password',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
            ),

          ],
        ),
      ),
    );
  }

  void _showSuccessAndGoLogin(BuildContext context) {
    AppToast.showSuccess(context, 'Password updated! Please sign in.');
    // signOut() already called in the controller; router will redirect to /login
    // but we force it here for immediacy.
    context.goNamed(RouteNames.login);
  }
}
