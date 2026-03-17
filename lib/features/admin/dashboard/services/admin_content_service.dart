/// Admin Content Service — FR 3.5 Official Announcements.
///
/// Allows Super Admins to publish university-wide announcements that
/// bypass the normal student-submission approval queue.
///
/// Posts inserted via this service are stamped with:
///   status    = 'approved'  — never enters the pending queue
///   is_sticky = true        — pinned to the top of student feeds
library;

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
  /// The post is inserted directly with `status = 'approved'` and
  /// `is_sticky = true`, so it appears immediately at the top of
  /// every student's feed without going through the approval queue.
  ///
  /// [clubId] is optional — pass null for a university-wide post
  /// that is not scoped to a specific club.
  Future<void> createOfficialAnnouncement({
    required String title,
    required String content,
    String? clubId,
    bool isSticky = true,
  }) async {
    // Resolve the currently authenticated admin's profile ID.
    final userId = SupabaseService.currentUser?.id;
    String? adminProfileId;

    if (userId != null) {
      final profile = await SupabaseService.from(Tables.profile)
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      adminProfileId = profile?['id'] as String?;
    }

    await SupabaseService.from(Tables.posts).insert({
      if (adminProfileId != null) 'created_by_id': adminProfileId,
      if (clubId != null) 'club_id': clubId,
      'title': title,
      'content': content,
      'status': 'approved',
      'is_sticky': isSticky,
      'created_at': DateTime.now().toIso8601String(),
    });

    // FR 1.3 — Audit Trail (fire-and-forget)
    AuditService.instance.logAction(
      action: 'OFFICIAL_ANNOUNCEMENT',
      entity: 'post',
      description: 'Published official announcement: "$title".',
      metadata: {
        'title': title,
        'status': 'approved',
        'is_sticky': isSticky,
        if (clubId != null) 'club_id': clubId,
      },
    );
  }
}
