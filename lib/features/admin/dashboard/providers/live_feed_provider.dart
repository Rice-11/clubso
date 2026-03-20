/// Live Campus Feed Provider — Admin Moderation View.
///
/// Queries all non-removed posts across every club, ordered by recency.
/// Used exclusively by [LiveCampusFeedScreen] for system-wide moderation.
///
/// Uses LEFT JOIN on club (no !inner) so Official Announcements posted to
/// the "University Administration" system club are also surfaced.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../mobile/social/models/post_model.dart';

/// All active posts system-wide, newest first. Excludes taken-down content.
///
/// Invalidate via [ref.invalidate(liveFeedProvider)] after a moderation
/// action to instantly refresh the feed without a full screen rebuild.
final liveFeedProvider = FutureProvider.autoDispose<List<PostModel>>((ref) async {
  final data = await SupabaseService.from(Tables.posts)
      .select('''
        *,
        club:club(id, name, logo_url),
        author:profile!posts_by_id(id, full_name, avatar_url)
      ''')
      .neq('moderation_status', 'rejected')
      .order('is_pinned', ascending: false)
      .order('created_at', ascending: false)
      .limit(50);

  return (data as List).map((e) => PostModel.fromJson(e)).toList();
});
