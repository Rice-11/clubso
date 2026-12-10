import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../mobile/social/models/post_model.dart';

/// Loads up to 50 non-rejected posts across all clubs, newest and pinned first.
/// Uses a left join on club so official announcements on the system club also appear.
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
