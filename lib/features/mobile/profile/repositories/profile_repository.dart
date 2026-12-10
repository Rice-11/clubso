library;

import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/user_profile_model.dart';

class ProfileRepository {
  ProfileRepository._();
  static final ProfileRepository instance = ProfileRepository._();

  SupabaseClient get _client => SupabaseService.client;

  // Shared student query fields (includes created_at as a fallback for year/semester).
  static const _studentSelect = '''
    student:student(
      student_id_number, faculty, program, academic_year, semester,
      skill_tags, portfolio_url, university_id, created_at,
      university:universities(name)
    )
  ''';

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

  Future<UserProfileModel> updateProfile({
    required String profileId,
    String? username,
    String? phoneNumber,
    String? bio,
    List<String>? interests,
    String? studentIdNumber,
    List<String>? skillTags,
    String? portfolioUrl,
    int? yearOfStudy,
    int? semester,
  }) async {
    try {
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

  /// Uploads an avatar image using a timestamped filename so caches refresh right away.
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

    // Storage rules expect files under the user's auth ID folder.
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) throw const AuthException('Not authenticated');

    try {
      // Remove old avatar files so storage doesn't pile up.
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
        // Keep going with the upload even if deleting old files fails.
      }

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

  /// Checks the current password by signing in again before setting the new password.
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

    try {
      await _client.auth.signInWithPassword(
        email: email,
        password: oldPassword,
      );
    } catch (_) {
      throw const AuthException('Current password is incorrect');
    }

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
