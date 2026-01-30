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
