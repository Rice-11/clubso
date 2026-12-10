/// Publishes official university-wide announcements straight to the student feed without review.
/// Uses a hidden "University Administration" system club because every post must link to a club to show up in feeds.
library;

import 'package:flutter/foundation.dart';

import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/core/services/audit_service.dart';
import 'package:clubso/core/services/supabase_service.dart';

class AdminContentService {
  AdminContentService._();

  static final AdminContentService instance = AdminContentService._();

  Future<void> createOfficialAnnouncement({
    required String title,
    required String content,
    required String universityId,
    String? clubId,
    bool isSticky = true,
  }) async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) {
      throw StateError('Not authenticated. Sign in before publishing.');
    }

    final profileRow = await SupabaseService.from(Tables.profile)
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();

    if (profileRow == null) {
      throw StateError(
        'Admin profile not found. Ensure a profile row exists for this user.',
      );
    }
    final adminProfileId = profileRow['id'] as String;

    final resolvedClubId = clubId ??
        await _resolveSystemClubId(
          universityId: universityId,
          ownerProfileId: adminProfileId,
        );

    final postPayload = <String, dynamic>{
      'club_id': resolvedClubId,
      'posts_by_id': adminProfileId,
      'title': title,
      'content': content,
      'post_type': 'announcement',
      'is_private': false,
      'moderation_status': 'approved',
      'is_pinned': isSticky,
    };

    try {
      await SupabaseService.from(Tables.posts).insert(postPayload);
    } catch (e) {
      debugPrint('[AdminContentService] posts insert FAILED');
      debugPrint('[AdminContentService] payload: $postPayload');
      debugPrint('[AdminContentService] error: $e');
      rethrow;
    }

    AuditService.instance.logAction(
      action: 'OFFICIAL_ANNOUNCEMENT',
      entity: 'post',
      description: 'Published official announcement: "$title".',
      metadata: {
        'title': title,
        'moderation_status': 'approved',
        'is_pinned': isSticky,
        'club_id': resolvedClubId,
      },
    );
  }

  /// Finds or creates the "University Administration" club so admin posts have a valid club_id.
  Future<String> _resolveSystemClubId({
    required String universityId,
    required String ownerProfileId,
  }) async {
    const systemClubName = 'University Administration';

    final existing = await SupabaseService.from(Tables.club)
        .select('id')
        .eq('university_id', universityId)
        .eq('name', systemClubName)
        .maybeSingle();

    if (existing != null) {
      return existing['id'] as String;
    }

    final clubPayload = <String, dynamic>{
      'name': systemClubName,
      'description': 'Official university-wide communications channel.',
      'category': 'Administration',
      'status': 'active',
      'university_id': universityId,
      'owner_id': ownerProfileId,
      'created_by_id': ownerProfileId, // Required by the database.
      'created_at': DateTime.now().toIso8601String(),
    };

    try {
      final created = await SupabaseService.from(Tables.club)
          .insert(clubPayload)
          .select('id');
      if (created.isEmpty) {
        throw Exception(
          'Club insert succeeded but no row returned (permission issue?)',
        );
      }
      return created.first['id'] as String;
    } catch (e) {
      debugPrint('[AdminContentService] club insert FAILED');
      debugPrint('[AdminContentService] payload: $clubPayload');
      debugPrint('[AdminContentService] error: $e');
      rethrow;
    }
  }
}
