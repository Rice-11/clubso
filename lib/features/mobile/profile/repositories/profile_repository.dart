/// Profile repository for CLUBSO mobile app.
library;

import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/user_profile_model.dart';

/// Repository for student profile operations.
class ProfileRepository {
  ProfileRepository._();
  static final ProfileRepository instance = ProfileRepository._();

  SupabaseClient get _client => SupabaseService.client;

  // ─────────────────────────────────────────
  // Read
  // ─────────────────────────────────────────

  // Reusable student join fragment (includes created_at for year/sem calculation).
  static const _studentSelect = '''
    student:student(
      student_id_number, faculty, program, academic_year, semester,
      skill_tags, portfolio_url, university_id, created_at,
      university:universities(name)
    )
  ''';

  /// Fetches the profile for [profileId].
  ///
  /// Joins with [Tables.student] and [Tables.universities] for full data.
  Future<UserProfileModel> getProfile(String profileId) async {
    try {
      final data = await _client
          .from(Tables.profile)
          .select('*, $_studentSelect')
          .eq('id', profileId)
          .single();

      return UserProfileModel.fromJson(data);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') throw NotFoundException.profile(profileId);
      throw NetworkException.serverError(e.message);
    }
  }

  /// Fetches the currently signed-in user's profile.
  Future<UserProfileModel?> getMyProfile() async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) return null;

    try {
      final data = await _client
          .from(Tables.profile)
          .select('*, $_studentSelect')
          .eq('user_id', userId)
          .single();

      return UserProfileModel.fromJson(data);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') return null;
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Update
  // ─────────────────────────────────────────

  /// Updates editable profile fields for the current user.
  ///
  /// Patches the `profile` table (phone, bio, interests) and the `student`
  /// table (faculty, program, skill_tags, portfolio_url) in one operation.
  /// Academic year and semester are auto-recalculated and written back.
  Future<UserProfileModel> updateProfile({
    required String profileId,
    String? username,
    String? phoneNumber,
    String? bio,
    List<String>? interests,
    // Student fields
    String? studentIdNumber,
    List<String>? skillTags,
    String? portfolioUrl,
    int? yearOfStudy,
    int? semester,
  }) async {
    try {
      // ── profile table ────────────────────────────────────────────────────────
      final profileUpdates = <String, dynamic>{
        if (username != null) 'username': username,
        if (phoneNumber != null) 'phone_number': phoneNumber,
        if (bio != null) 'bio': bio,
        if (interests != null) 'interests': interests,
        'updated_at': DateTime.now().toIso8601String(),
      };
      await _client
          .from(Tables.profile)
          .update(profileUpdates)
          .eq('id', profileId);

      // ── student table ────────────────────────────────────────────────────────
      final studentUpdates = <String, dynamic>{
        if (studentIdNumber != null) 'student_id_number': studentIdNumber,
        if (skillTags != null) 'skill_tags': skillTags,
        if (portfolioUrl != null) 'portfolio_url': portfolioUrl,
        if (yearOfStudy != null) 'academic_year': yearOfStudy,
        if (semester != null) 'semester': semester,
      };
      if (studentUpdates.isNotEmpty) {
        await _client
            .from(Tables.student)
            .update(studentUpdates)
            .eq('profile_id', profileId);
      }

      // ── re-fetch full profile ────────────────────────────────────────────────
      final data = await _client
          .from(Tables.profile)
          .select('*, $_studentSelect')
          .eq('id', profileId)
          .single();

      return UserProfileModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Updates the showcase badge IDs (max [AppConstants.maxShowcaseBadges]).
  Future<void> updateShowcaseBadges({
    required String profileId,
    required List<String> badgeIds,
  }) async {
    if (badgeIds.length > AppConstants.maxShowcaseBadges) {
      throw ValidationException(
        'You can only showcase up to ${AppConstants.maxShowcaseBadges} badges',
      );
    }

    try {
      await _client
          .from(Tables.profile)
          .update({'showcase_badge_ids': badgeIds})
          .eq('id', profileId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Avatar upload
  // ─────────────────────────────────────────

  /// Uploads an avatar image for [profileId] and updates the profile row.
  ///
  /// Uses a timestamp-based filename so every upload produces a unique URL,
  /// which forces the CDN and image cache to fetch the new image immediately
  /// instead of serving the stale cached version.
  ///
  /// Returns the public URL of the uploaded image.
  Future<String> uploadAvatar({
    required String profileId,
    required File file,
  }) async {
    final sizeInMB = await file.length() / (1024 * 1024);
    if (sizeInMB > AppConstants.maxAvatarSizeMB) {
      throw ValidationException(
        'Avatar must be smaller than ${AppConstants.maxAvatarSizeMB}MB',
      );
    }

    // Storage RLS policies use auth.uid() as the top-level folder.
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) throw const AuthException('Not authenticated');

    try {
      // Delete all previous avatars for this user so old files don't accumulate.
      try {
        final existing = await SupabaseService.storage
            .from(AppConstants.avatarsBucket)
            .list(path: userId);
        if (existing.isNotEmpty) {
          final paths = existing.map((f) => '$userId/${f.name}').toList();
          await SupabaseService.storage
              .from(AppConstants.avatarsBucket)
              .remove(paths);
        }
      } catch (_) {
        // Non-fatal — proceed with upload even if cleanup fails.
      }

      // Timestamp filename guarantees a new URL on every upload, so the CDN
      // and CachedNetworkImage both see a cache miss and fetch immediately.
      final ext = file.path.split('.').last.toLowerCase();
      final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await SupabaseService.storage
          .from(AppConstants.avatarsBucket)
          .upload(
            path,
            file,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _imageMimeType(ext),
            ),
          );

      final url = SupabaseService.storage
          .from(AppConstants.avatarsBucket)
          .getPublicUrl(path);

      await _client
          .from(Tables.profile)
          .update({'avatar_url': url})
          .eq('id', profileId);

      return url;
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // 2FA
  // ─────────────────────────────────────────

  /// Enables or disables two-factor authentication for [profileId].
  Future<void> set2FAEnabled({
    required String profileId,
    required bool enabled,
  }) async {
    try {
      await _client
          .from(Tables.profile)
          .update({'is_2fa_enabled': enabled})
          .eq('id', profileId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Public profile data
  // ─────────────────────────────────────────

  /// Returns the active club memberships for [profileId] (public profile view).
  Future<List<Map<String, dynamic>>> getPublicMemberships(
    String profileId,
  ) async {
    try {
      final data = await _client
          .from(Tables.clubMemberships)
          .select('role, joined_at, club:club(id, name, logo_url, category)')
          .eq('profile_id', profileId)
          .eq('status', 'active')
          .order('joined_at');
      return List<Map<String, dynamic>>.from(data as List);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns up to 5 events [profileId] has checked into, newest first.
  Future<List<Map<String, dynamic>>> getPublicEvents(
    String profileId,
  ) async {
    try {
      final data = await _client
          .from(Tables.eventRegistrations)
          .select('checked_in_at, event:event(id, title, start_time, event_type)')
          .eq('profile_id', profileId)
          .not('checked_in_at', 'is', null)
          .order('checked_in_at', ascending: false)
          .limit(5);
      return List<Map<String, dynamic>>.from(data as List);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Change password
  // ─────────────────────────────────────────

  /// Changes the current user's password.
  ///
  /// Verifies [oldPassword] by re-authenticating before updating.
  /// Throws [AuthException] with a user-facing message if the old password
  /// is wrong or the update fails.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final email = _client.auth.currentUser?.email;
    if (email == null) throw const AuthException('Not authenticated');

    if (newPassword == oldPassword) {
      throw const ValidationException(
        'New password must be different from your current password.',
      );
    }

    // Verify old password.
    try {
      await _client.auth.signInWithPassword(
        email: email,
        password: oldPassword,
      );
    } catch (_) {
      throw const AuthException('Current password is incorrect');
    }

    // Apply new password.
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      throw AuthException('Failed to update password', originalError: e);
    }
  }
}

String _imageMimeType(String ext) => switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
