/// Handles signing in, signing out, and checking admin roles.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import '../models/profile_model.dart';
import 'supabase_service.dart';

class AuthService {
  final SupabaseClient _client = SupabaseService.client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<ProfileModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw Exception('Invalid email or password');
      }

      final profileData = await _client
          .from(Tables.profile)
          .select()
          .eq('user_id', user.id)
          .single();

      return ProfileModel.fromJson(profileData);
    } on AuthException {
      // Return a generic message so attackers cannot tell whether an email exists.
      throw Exception('Invalid email or password');
    } on PostgrestException catch (e) {
      // Profile lookup failed after login, so sign out right away to avoid a partial session.
      await _client.auth.signOut();
      throw Exception('Database error: ${e.message}');
    } catch (e) {
      // Clean up any partial session on unexpected errors.
      await _client.auth.signOut();
      throw Exception('Login failed: $e');
    }
  }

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

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Ignore errors so sign-out never blocks the user.
    }
  }

  bool isSuperAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin';
  }

  bool isAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin' || profile.role == 'club_admin';
  }
}
