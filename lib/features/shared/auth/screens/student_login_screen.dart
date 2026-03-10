/// Student login screen — email + password auth for mobile users.
///
/// Spec rules:
///   C6  — 5 failed login attempts = 5-minute lockout.
///   C5  — Presidents / VPs must have 2FA (enforced at settings; here we just
///          honour the `is2FAEnabled` flag already set on the profile).
///   C18 — Deactivated accounts: "Your account has been deactivated."
library;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/auth_providers.dart';
import '../repositories/auth_repository.dart';
import '../../../mobile/profile/providers/profile_provider.dart';
import '../../../mobile/profile/repositories/profile_repository.dart';

// ─────────────────────────────────────────────────────────────────────────────
// State
// ─────────────────────────────────────────────────────────────────────────────

class _LoginState {
  const _LoginState({
    this.isLoading = false,
    this.errorMessage,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  final bool isLoading;
  final String? errorMessage;

  /// Number of consecutive failed login attempts in the current lock window.
  final int failedAttempts;

  /// Non-null while the account is locked (5 failed attempts → 5-min cooldown).
  final DateTime? lockedUntil;

  bool get isLocked =>
      lockedUntil != null && DateTime.now().isBefore(lockedUntil!);

  _LoginState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    int? failedAttempts,
    DateTime? lockedUntil,
  }) {
    return _LoginState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Controller
// ─────────────────────────────────────────────────────────────────────────────

class _LoginController extends Notifier<_LoginState> {
  @override
  _LoginState build() => const _LoginState();

  Future<void> signIn({required String email, required String password}) async {
    if (state.isLocked) return;

    state = state.copyWith(isLoading: true, clearError: true);

    // Block GoRouter redirect during the async post-login checks so the router
    // doesn't jump to home before we've finished the 2FA / isActive checks.
    ref.read(navBlockedProvider.notifier).set(true);

    // ── Step 1: Authenticate — only this step counts as a failed attempt ────
    try {
      await AuthRepository.instance.signInWithEmail(
        email: email,
        password: password,
      );
    } catch (e) {
      ref.read(navBlockedProvider.notifier).set(false);
      final attempts = state.failedAttempts + 1;
      if (attempts >= 5) {
        // C6 — 5-minute lockout after 5 consecutive failures.
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Too many failed attempts. Try again in 5 minutes.',
          failedAttempts: 0,
          lockedUntil: DateTime.now().add(const Duration(minutes: 5)),
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: _mapError(e.toString()),
          failedAttempts: attempts,
        );
      }
      return;
    }

    // ── Step 2: Post-login checks (separate catch — not a failed attempt) ───
    try {
      final profile = await ProfileRepository.instance.getMyProfile();

      if (profile == null) {
        await AuthRepository.instance.signOut();
        ref.read(navBlockedProvider.notifier).set(false);
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Account not found. Please complete registration first.',
          failedAttempts: 0,
        );
        return;
      }

      // C18 — Deactivated accounts cannot log in.
      if (!profile.isActive) {
        await AuthRepository.instance.signOut();
        ref.read(navBlockedProvider.notifier).set(false);
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Your account has been deactivated. Contact support.',
          failedAttempts: 0,
        );
        return;
      }

      // One-time metadata normalisation for accounts that bypassed the
      // registration wizard (e.g. seeded/test data). Once stamped, future
      // cold starts pass the fast-path metaComplete check immediately without
      // waiting for profileProvider to finish its async fetch.
      final meta = AuthRepository.instance.currentUser?.userMetadata;
      if (meta?['registration_complete'] != true) {
        try {
          await AuthRepository.instance.updateUser(
            data: {'registration_complete': true},
          );
        } catch (_) {} // best-effort — non-fatal
      }

      // Hydrate profileProvider before unblocking the router so the redirect
      // re-evaluation sees the loaded profile and skips the /register guard.
      // (profileProvider has its own independent load from the signedIn event,
      // but that may not have completed yet when navBlocked is cleared.)
      ref.read(profileProvider.notifier).setProfile(profile);

      // C5 — 2FA gate.
      if (profile.is2FAEnabled) {
        ref.read(pendingTwoFactorEmailProvider.notifier).set(email);
      }
      ref.read(navBlockedProvider.notifier).set(false);

      state = state.copyWith(
        isLoading: false,
        clearError: true,
        failedAttempts: 0,
      );
    } catch (e) {
      // Profile / network error after a successful sign-in — sign out cleanly
      // so the user isn't left in a half-authenticated state.
      ref.read(navBlockedProvider.notifier).set(false);
      await AuthRepository.instance.signOut();
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Something went wrong. Please try again.',
      );
    }
  }

  /// DEV ONLY — resets the lockout so you can attempt login again immediately.
  void resetLockout() {
    state = const _LoginState();
  }

  String _mapError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid') ||
        lower.contains('credentials') ||
        lower.contains('wrong') ||
        lower.contains('email') ||
        lower.contains('password')) {
      return 'Invalid email or password.';
    }
    if (lower.contains('deactivated') || lower.contains('disabled')) {
      return 'Your account has been deactivated. Contact support.';
    }
    return 'Invalid email or password.';
  }
}

final _loginControllerProvider =
    NotifierProvider<_LoginController, _LoginState>(_LoginController.new);

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class StudentLoginScreen extends ConsumerStatefulWidget {
  const StudentLoginScreen({super.key});

  @override
  ConsumerState<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends ConsumerState<StudentLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(_loginControllerProvider.notifier)
        .signIn(email: _emailCtrl.text.trim(), password: _passwordCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_loginControllerProvider);
    final theme = Theme.of(context);

    // Show error / lockout toasts instead of shifting the layout.
    ref.listen<_LoginState>(_loginControllerProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      // ── DEV PANEL (debug builds only) ─────────────────────────────────────
      floatingActionButton: kDebugMode
          ? FloatingActionButton.small(
              heroTag: 'dev-panel',
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              tooltip: 'Dev Console',
              onPressed: () => _showDevPanel(context, ref),
              child: const Text(
                'DEV',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 16),

                        // ── Logo ─────────────────────────────────────────────
                        Icon(
                          Icons.account_balance_rounded,
                          size: 72,
                          color: AppColors.brand,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Welcome back',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sign in to your CLUBSO account',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),

                        // ── Email ─────────────────────────────────────────────
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enabled: !state.isLoading && !state.isLocked,
                          decoration: const InputDecoration(
                            labelText: 'University Email',
                            hintText: 'student@university.edu.my',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!v.trim().contains('@')) {
                              return 'Enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // ── Password ──────────────────────────────────────────
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          enabled: !state.isLoading && !state.isLocked,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: '••••••••',
                            prefixIcon: const Icon(Icons.lock_outlined),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Password is required';
                            }
                            return null;
                          },
                        ),

                        // ── Forgot password link ──────────────────────────────
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () =>
                                context.pushNamed(RouteNames.forgotPassword),
                            child: const Text('Forgot password?'),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // ── Sign in button ────────────────────────────────────
                        FilledButton(
                          onPressed: (state.isLoading || state.isLocked)
                              ? null
                              : _submit,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: const StadiumBorder(),
                          ),
                          child: state.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Sign In',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 32),

                        // ── Sign up row ───────────────────────────────────────
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account?",
                              style: theme.textTheme.bodyMedium,
                            ),
                            TextButton(
                              onPressed: () =>
                                  context.pushNamed(RouteNames.register),
                              child: const Text('Sign Up'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // ── UI Catalog icon (debug only) ─────────────────────────
            if (kDebugMode)
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: const Icon(Icons.palette_outlined),
                  tooltip: 'UI Preview Catalog',
                  onPressed: () => context.pushNamed(RouteNames.uiCatalog),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEV panel (debug builds only)
// ─────────────────────────────────────────────────────────────────────────────

void _showDevPanel(BuildContext context, WidgetRef ref) {
  final state = ref.read(_loginControllerProvider);
  showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.developer_mode, color: Colors.deepPurple),
                const SizedBox(width: 8),
                Text(
                  'Developer Console',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Debug build only — not visible in production',
              style: Theme.of(
                ctx,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey),
            ),
            const Divider(height: 24),

            // Status
            _DevRow(
              label: 'Failed attempts',
              value: '${state.failedAttempts} / 5',
            ),
            _DevRow(
              label: 'Lockout active',
              value: state.isLocked
                  ? 'YES — until ${state.lockedUntil!.toLocal().toString().substring(11, 19)}'
                  : 'No',
              valueColor: state.isLocked ? Colors.red : Colors.green,
            ),
            const SizedBox(height: 16),

            // Actions
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.lock_open, color: Colors.deepPurple),
                label: const Text(
                  'Reset Lockout & Attempt Counter',
                  style: TextStyle(color: Colors.deepPurple),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.deepPurple),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  ref.read(_loginControllerProvider.notifier).resetLockout();
                  Navigator.of(ctx).pop();
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _DevRow extends StatelessWidget {
  const _DevRow({required this.label, required this.value, this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
