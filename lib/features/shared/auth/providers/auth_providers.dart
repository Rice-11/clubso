/// Authentication providers for CLUBSO.
///
/// Riverpod providers for auth state and operations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/auth_repository.dart';

/// Tracks whether [SupabaseService] has been initialized.
///
/// Flipped to `true` by [AppSplashScreen] after `SupabaseService.initialize()`
/// completes. The router provider watches this to wire up the auth-state
/// subscription without crashing on cold start (when Supabase isn't ready yet).
final supabaseReadyProvider = NotifierProvider<_ReadyNotifier, bool>(
  _ReadyNotifier.new,
);

class _ReadyNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  // ignore: use_setters_to_change_properties
  void set(bool value) => state = value;
}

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
/// Returns an empty stream before Supabase is initialized to prevent crashes
/// on cold start. Rebuilds automatically once [supabaseReadyProvider] flips.
final authStateProvider = StreamProvider<AuthState>((ref) {
  final isReady = ref.watch(supabaseReadyProvider);
  if (!isReady) return const Stream.empty();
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

/// Locks the [StudentLoginScreen] PageView swipe once the registration wizard
/// has advanced past the email step.
///
/// Set to `true` by [RegistrationScreen] when the user moves to the OTP step.
/// Cleared when the user returns to the email step or the screen is disposed.
/// While `true`, the parent PageView uses [NeverScrollableScrollPhysics] so
/// the user cannot swipe back to the login page mid-registration.
final registrationLockedProvider = NotifierProvider<_BoolNotifier, bool>(
  _BoolNotifier.new,
);

/// Signals that the admin session was terminated due to inactivity.
///
/// Set to `true` by [DashboardShell] before signing out on idle timeout.
/// Read by [LoginScreen] on mount to show the session-expired banner.
/// Automatically reset to `false` after the banner is displayed.
final sessionExpiredProvider = NotifierProvider<_SessionExpiredNotifier, bool>(
  _SessionExpiredNotifier.new,
);

class _SessionExpiredNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  // ignore: use_setters_to_change_properties
  void set(bool value) => state = value;
}
