/// Authentication Service for CLUBSO.
///
/// Handles user authentication, profile fetching, and RBAC logic.
/// Implements OWASP-compliant error handling.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import '../models/profile_model.dart';
import 'supabase_service.dart';

/// Authentication service with RBAC support.
///
/// Usage:
/// ```dart
/// final authService = AuthService();
/// final profile = await authService.signInWithEmail(
///   email: 'admin@example.com',
///   password: 'password123',
/// );
/// if (authService.isSuperAdmin(profile)) {
///   // Grant admin access
/// }
/// ```
class AuthService {
  final SupabaseClient _client = SupabaseService.client;

  /// Get current authenticated user.
  User? get currentUser => _client.auth.currentUser;

  /// Stream of authentication state changes.
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Sign in with email and password.
  ///
  /// Returns [ProfileModel] with role information on success.
  /// Throws generic exceptions to prevent account enumeration (OWASP).
  Future<ProfileModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      // Step 1: Authenticate with Supabase Auth
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      // Step 2: Validate user exists
      final user = response.user;
      if (user == null) {
        throw Exception('Invalid email or password');
      }

      // Step 3: Get profile from profile table (singular)
      final profileData = await _client
          .from(Tables.profile)
          .select()
          .eq('user_id', user.id)
          .single();

      return ProfileModel.fromJson(profileData);
    } on AuthException {
      // OWASP: Return generic error to prevent account enumeration.
      // No session was created — auth itself failed, nothing to clean up.
      throw Exception('Invalid email or password');
    } on PostgrestException catch (e) {
      // Auth succeeded (session created) but the profile query failed.
      // Sign out immediately so we never leave an orphaned session that
      // the router could react to and redirect as if the user is logged in.
      await _client.auth.signOut();
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      // Unknown failure after a potentially successful auth — sign out to
      // ensure we don't leave a live session behind.
      await _client.auth.signOut();
      throw Exception('Login failed: $e');
    }
  }

  /// Get current user's profile with role.
  Future<ProfileModel?> getCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from(Tables.profile)
          .select()
          .eq('user_id', user.id)
          .single();

      return ProfileModel.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  /// Sign out current user.
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Sign out should always succeed from user perspective
    }
  }

  /// Check if profile has super_admin role.
  bool isSuperAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin';
  }

  /// Check if profile has admin privileges (super_admin or club_admin).
  bool isAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin' || profile.role == 'club_admin';
  }
}
