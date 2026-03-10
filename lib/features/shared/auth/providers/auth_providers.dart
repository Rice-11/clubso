/// Authentication providers for CLUBSO.
///
/// Riverpod providers for auth state and operations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/auth_repository.dart';

/// Provider for the auth repository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository.instance;
});

/// Provider for the current user.
///
/// Returns null if not signed in.
final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authRepositoryProvider).currentUser;
});

/// Provider for whether user is authenticated.
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(currentUserProvider) != null;
});

/// Stream provider for auth state changes.
///
/// Use this to reactively respond to sign in/out events.
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Provider for the current auth event.
///
/// Useful for detecting specific events like signed in, signed out, etc.
final authEventProvider = Provider<AuthChangeEvent?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (state) => state.event,
    loading: () => null,
    error: (_, _) => null,
  );
});

// ─────────────────────────────────────────────────────────────────────────────
// Login 2FA gate providers
// ─────────────────────────────────────────────────────────────────────────────

/// Temporarily blocks GoRouter redirect while the login controller performs
/// the async post-login checks (isActive, is2FAEnabled, profile load).
///
/// Set to `true` immediately before calling `signInWithEmail`, then set back
/// to `false` once the checks complete. While `true` the redirect returns
/// `null` (no navigation), preventing the router from jumping to home before
/// the 2FA check is done.
final navBlockedProvider = NotifierProvider<_BoolNotifier, bool>(
  _BoolNotifier.new,
);

class _BoolNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  // ignore: use_setters_to_change_properties
  void set(bool value) => state = value;
}

/// Holds the email address that is awaiting 2FA verification.
///
/// Non-null → router redirects to `/verify-otp`.
/// Cleared by [TwoFactorScreen] after the OTP is successfully verified.
final pendingTwoFactorEmailProvider =
    NotifierProvider<_NullableStringNotifier, String?>(
      _NullableStringNotifier.new,
    );

class _NullableStringNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  // ignore: use_setters_to_change_properties
  void set(String? value) => state = value;
}
