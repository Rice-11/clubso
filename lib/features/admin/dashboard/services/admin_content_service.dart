/// Admin Content Service — FR 3.5 Official Announcements.
///
/// Allows Super Admins to publish university-wide announcements that
/// bypass the normal student-submission approval queue.
///
/// SCHEMA REFERENCE (ground-truthed from working insert functions):
///   club  table required: name, category, status, university_id,
///                         owner_id, created_by_id, created_at
///   posts table required: club_id, posts_by_id, title, post_type,
///                         is_private, moderation_status, is_pinned
///
/// WHY SYSTEM CLUB: posts.club_id is NOT NULL and drives the INNER JOIN
/// in getFeed. Making it nullable would silently exclude admin posts from
/// the student feed. A permanent "University Administration" system club
/// satisfies the constraint and surfaces correctly in the feed UI.
library;

import 'package:flutter/foundation.dart';

import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/core/services/audit_service.dart';
import 'package:clubso/core/services/supabase_service.dart';

/// Singleton service for admin-authored official content.
class AdminContentService {
  AdminContentService._();

  static final AdminContentService instance = AdminContentService._();

  // ============================================================
  // FR 3.5 — Official Announcement
  // ============================================================

  /// Publishes an official university-wide announcement.
  ///
  /// [universityId] is resolved upstream by [adminSessionProvider] —
  /// callers must pass the admin's university_id from that provider.
  ///
  /// Resolves (or lazily creates) the "University Administration" system club
  /// when no [clubId] is supplied, satisfying the NOT NULL constraint on
  /// posts.club_id without breaking the feed INNER JOIN.
  Future<void> createOfficialAnnouncement({
    required String title,
    required String content,
    required String universityId,
    String? clubId,
    bool isSticky = true,
  }) async {
    // ── Step 1: Resolve admin profile ID ──────────────────────────────────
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

    // ── Step 2: Resolve system club ────────────────────────────────────────
    // universityId is injected by the caller (from adminSessionProvider) —
    // no more .limit(1) hack against the universities table.
    final resolvedClubId = clubId ??
        await _resolveSystemClubId(
          universityId: universityId,
          ownerProfileId: adminProfileId,
        );

    // ── Step 3: Build post payload ─────────────────────────────────────────
    // Ground-truthed against SocialRepository.createPost (the working insert).
    // Required NOT NULL columns: club_id, posts_by_id, title, post_type,
    //   is_private, moderation_status, is_pinned.
    final postPayload = <String, dynamic>{
      'club_id': resolvedClubId,
      'posts_by_id': adminProfileId,
      'title': title,
      'content': content,
      'post_type': 'announcement',
      'is_private': false,        // University-wide → always public
      'moderation_status': 'approved',
      'is_pinned': isSticky,
    };

    try {
      await SupabaseService.from(Tables.posts).insert(postPayload);
    } catch (e) {
      // Print the exact payload so schema mismatches are immediately visible.
      debugPrint('[AdminContentService] posts insert FAILED');
      debugPrint('[AdminContentService] payload: $postPayload');
      debugPrint('[AdminContentService] error: $e');
      rethrow;
    }

    // ── Step 4: Audit trail (fire-and-forget) ──────────────────────────────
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

  // ============================================================
  // System Club Resolution
  // ============================================================

  /// Finds or lazily creates the "University Administration" system club.
  ///
  /// The club payload mirrors [registerNewClub] in club_registry_service.dart
  /// (the proven working insert) — every NOT NULL column is explicitly set:
  ///   name, category, status, university_id, owner_id, created_by_id, created_at.
  Future<String> _resolveSystemClubId({
    required String universityId,
    required String ownerProfileId,
  }) async {
    const systemClubName = 'University Administration';

    // Fast path — club already exists for this university.
    final existing = await SupabaseService.from(Tables.club)
        .select('id')
        .eq('university_id', universityId)
        .eq('name', systemClubName)
        .maybeSingle();

    if (existing != null) {
      return existing['id'] as String;
    }

    // First-time setup — build a complete club row matching the working schema.
    // Ground-truthed from club_registry_service.dart:235-243.
    final clubPayload = <String, dynamic>{
      'name': systemClubName,
      'description': 'Official university-wide communications channel.',
      'category': 'Administration',
      'status': 'active',
      'university_id': universityId,
      'owner_id': ownerProfileId,
      'created_by_id': ownerProfileId,   // NOT NULL — was the crash cause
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
