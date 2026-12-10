/// Providers that hold sign-in state and temporary login flags.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/auth_repository.dart';

/// Becomes true once Supabase finishes starting up, so the router waits before reading auth state.
final supabaseReadyProvider = NotifierProvider<_ReadyNotifier, bool>(
  _ReadyNotifier.new,
);

class _ReadyNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  // ignore: use_setters_to_change_properties
  void set(bool value) => state = value;
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository.instance;
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authRepositoryProvider).currentUser;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(currentUserProvider) != null;
});

/// Live stream of sign-in and sign-out events; stays empty until Supabase is ready so startup doesn't crash.
final authStateProvider = StreamProvider<AuthState>((ref) {
  final isReady = ref.watch(supabaseReadyProvider);
  if (!isReady) return const Stream.empty();
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final authEventProvider = Provider<AuthChangeEvent?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (state) => state.event,
    loading: () => null,
    error: (_, _) => null,
  );
});

/// Temporarily pauses automatic page redirects while login checks run (such as 2FA and active status).
final navBlockedProvider = NotifierProvider<_BoolNotifier, bool>(
  _BoolNotifier.new,
);

class _BoolNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  // ignore: use_setters_to_change_properties
  void set(bool value) => state = value;
}

/// Email waiting for 2FA code entry; while set, the router sends the user to the OTP screen.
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

/// Locks swiping back to the login page once the user passes the email step of registration.
final registrationLockedProvider = NotifierProvider<_BoolNotifier, bool>(
  _BoolNotifier.new,
);

/// True when an admin was signed out for inactivity, so the login screen knows to show a banner.
final sessionExpiredProvider = NotifierProvider<_SessionExpiredNotifier, bool>(
  _SessionExpiredNotifier.new,
);

class _SessionExpiredNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  // ignore: use_setters_to_change_properties
  void set(bool value) => state = value;
}
