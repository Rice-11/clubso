/// Communication Providers — Admin Announcements.
///
/// Fetches all official announcements published by the admin's university.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../mobile/social/models/post_model.dart';
import '../../dashboard/providers/admin_session_provider.dart';

/// Data class for announcement metadata in the management UI.
class AnnouncementSummary {
  final PostModel post;
  final DateTime createdAt;
  final bool isSticky;
  final int studentViews; // Approximated from engagement

  AnnouncementSummary({
    required this.post,
    required this.createdAt,
    required this.isSticky,
    required this.studentViews,
  });
}

/// Fetches all official announcements for the admin's university,
/// scoped via the system club "University Administration".
///
/// Returns newest first.
final announcementsProvider =
    FutureProvider.autoDispose<List<PostModel>>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);

  // Query for posts from the "University Administration" system club
  // scoped to this university.
  final response = await SupabaseService.from(Tables.posts)
      .select(
        '''
        *,
        club:club(id, name, logo_url),
        author:profile!posts_by_id(id, full_name, avatar_url)
        ''',
      )
      .eq('post_type', 'announcement')
      .eq('club.university_id', universityId)
      .neq('moderation_status', 'rejected')
      .order('created_at', ascending: false)
      .limit(100);

  return (response as List).map((e) => PostModel.fromJson(e)).toList();
});

/// Unpins an announcement so it no longer appears at the top.
final unpinAnnouncementProvider =
    Provider<Future<void> Function(String)>((ref) {
  return (String postId) async {
    await SupabaseService.from(Tables.posts)
        .update({'is_pinned': false})
        .eq('id', postId);

    // Invalidate the announcements cache so the UI updates.
    ref.invalidate(announcementsProvider);
  };
});
