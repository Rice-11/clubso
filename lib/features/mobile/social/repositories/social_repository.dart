library;

import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/comment_model.dart';
import '../models/post_model.dart';
import '../models/report_model.dart';

class SocialRepository {
  SocialRepository._();
  static final SocialRepository instance = SocialRepository._();

  SupabaseClient get _client => SupabaseService.client;

  /// Returns all public posts for a campus plus private posts from clubs the student joined.
  Future<List<PostModel>> getFeed({
    required String universityId,
    List<String> memberClubIds = const [],
    int page = 0,
    int pageSize = 20,
  }) async {
    try {
      final orFilter = memberClubIds.isEmpty
          ? 'is_private.eq.false'
          : 'is_private.eq.false,club_id.in.(${memberClubIds.join(',')})';

      final data = await _client
          .from(Tables.posts)
          .select('''
            *,
            club:club!inner(id, name, logo_url, university_id),
            author:profile!posts_by_id(id, full_name, avatar_url),
            post_comments(count),
            event:event(id, title, start_time, delay_minutes)
            ''')
          .eq('club.university_id', universityId)
          .neq('moderation_status', ModerationStatus.reviewedHidden.value)
          .or(orFilter)
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);

      return (data as List).map((e) => PostModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Fetches campus-wide admin announcements (posts without a club); skips optional fields so older database schemas still work.
  Future<List<PostModel>> getUniversityAnnouncements() async {
    try {
      final data = await _client
          .from(Tables.posts)
          .select('*, post_comments(count)')
          .isFilter('club_id', null)
          .order('created_at', ascending: false)
          .limit(10);

      return (data as List).map((e) => PostModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Fetches a club's posts, hiding private ones unless the viewer is a member.
  Future<List<PostModel>> getClubFeed({
    required String clubId,
    bool isMember = false,
    int page = 0,
    int pageSize = 20,
  }) async {
    try {
      var query = _client
          .from(Tables.posts)
          .select('''
            *,
            club:club(id, name, logo_url),
            author:profile!posts_by_id(id, full_name, avatar_url),
            post_comments(count),
            event:event(id, title, start_time, delay_minutes)
            ''')
          .eq('club_id', clubId)
          .neq('moderation_status', ModerationStatus.reviewedHidden.value);

      if (!isMember) query = query.eq('is_private', false);

      final data = await query
          .order('is_pinned', ascending: false)
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);

      return (data as List).map((e) => PostModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<PostModel>> getPinnedPosts(String clubId) async {
    try {
      final data = await _client
          .from(Tables.posts)
          .select(
            'id, title, post_type, is_pinned, created_at, club_id, posts_by_id',
          )
          .eq('club_id', clubId)
          .eq('is_pinned', true)
          .order('created_at', ascending: false);
      return (data as List).map((e) => PostModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<PostModel> getPost(String postId) async {
    try {
      final data = await _client
          .from(Tables.posts)
          .select('''
            *,
            club:club(id, name, logo_url),
            author:profile!posts_by_id(id, full_name, avatar_url),
            post_comments(count),
            event:event(id, title, start_time, delay_minutes)
            ''')
          .eq('id', postId)
          .single();

      return PostModel.fromJson(data);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') {
        throw NotFoundException.resource('Post', postId);
      }
      throw NetworkException.serverError(e.message);
    }
  }

  Future<PostModel> createPost({
    required String clubId,
    required String postedById,
    required String universityId,
    required PostType postType,
    required String caption,
    PostVisibility visibility = PostVisibility.public,
    String? imageUrl,
    String? contentJson,
    bool isPinned = false,
    String? eventId,
  }) async {
    try {
      final clubRow = await SupabaseService.from(
        Tables.club,
      ).select('status').eq('id', clubId).maybeSingle();
      if (clubRow == null) {
        throw NotFoundException.club(clubId);
      }

      final clubStatus = (clubRow['status'] as String?)?.toLowerCase() ?? '';
      if (clubStatus == 'suspended') {
        throw BusinessRuleException.clubSuspended();
      }
      if (clubStatus == 'inactive') {
        throw const BusinessRuleException(
          'This club has been deactivated. All club activities are suspended.',
        );
      }
      if (clubStatus != 'active') {
        throw BusinessRuleException.clubNotActive();
      }

      final data = await _client
          .from(Tables.posts)
          .insert({
            'club_id': clubId,
            'posts_by_id': postedById,
            'title': caption,
            'post_type': postType.value,
            'is_private': visibility == PostVisibility.membersOnly,
            'post_image_url': imageUrl,
            'content': contentJson,
            'moderation_status': ModerationStatus.clean.value,
            'is_pinned': isPinned,
            if (eventId != null) 'event_id': eventId,
          })
          .select('''
            *,
            club:club(id, name, logo_url),
            author:profile!posts_by_id(id, full_name, avatar_url),
            event:event(id, title, start_time, delay_minutes)
            ''')
          .single();

      return PostModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<String> uploadPostImage({
    required String postId,
    required File file,
  }) async {
    try {
      final ext = file.path.split('.').last.toLowerCase();
      final path = '$postId/image.$ext';

      await SupabaseService.storage
          .from(AppConstants.postImagesBucket)
          .upload(
            path,
            file,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _imageMimeType(ext),
            ),
          );

      return SupabaseService.storage
          .from(AppConstants.postImagesBucket)
          .getPublicUrl(path);
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Deletes a post (authors can only delete within 5 minutes).
  Future<void> deletePost(String postId) async {
    try {
      await _client.from(Tables.posts).delete().eq('id', postId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Votes on a poll using the cast_poll_vote database function (repeating a vote leaves counts unchanged).
  Future<List<PollOption>> votePoll({
    required String postId,
    required int optionIndex,
    required String voterProfileId,
  }) async {
    try {
      final result = await _client.rpc(
        'cast_poll_vote',
        params: {
          'p_post_id': postId,
          'p_option_index': optionIndex,
          'p_voter_profile_id': voterProfileId,
        },
      );
      final list = result as List;
      return list
          .map((e) => PollOption.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<int?> getUserPollVote({
    required String postId,
    required String voterProfileId,
  }) async {
    try {
      final result = await _client.rpc(
        'get_poll_vote',
        params: {'p_post_id': postId, 'p_voter_profile_id': voterProfileId},
      );
      return result as int?;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> likePost(String postId) async {
    try {
      await _client.rpc('increment_post_likes', params: {'post_id': postId});
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> unlikePost(String postId) async {
    try {
      await _client.rpc('decrement_post_likes', params: {'post_id': postId});
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<CommentModel>> getComments(String postId) async {
    try {
      final data = await _client
          .from(Tables.postComments)
          .select('''
            *,
            author:profile!author_id(id, full_name, avatar_url)
            ''')
          .eq('post_id', postId)
          .eq('is_hidden', false)
          .order('created_at');

      return (data as List).map((e) => CommentModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<CommentModel> addComment({
    required String postId,
    required String authorId,
    required String content,
  }) async {
    try {
      // Look up the student ID since post_comments requires it.
      final studentRow = await _client
          .from(Tables.student)
          .select('id')
          .eq('profile_id', authorId)
          .single();
      final studentId = studentRow['id'] as String;

      final data = await _client
          .from(Tables.postComments)
          .insert({
            'post_id': postId,
            'student_id': studentId,
            'author_id': authorId,
            'content': content,
            'moderation_status': ModerationStatus.clean.value,
            'is_hidden': false,
          })
          .select('''
            *,
            author:profile(id, full_name, avatar_url)
            ''')
          .single();

      return CommentModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> deleteComment(String commentId) async {
    try {
      await _client.from(Tables.postComments).delete().eq('id', commentId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> hideComment(String commentId) async {
    try {
      await _client
          .from(Tables.postComments)
          .update({'is_hidden': true})
          .eq('id', commentId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<CommentModel>> getClubComments(String clubId) async {
    try {
      // Tell Supabase which foreign key links author_id to the profile table.
      final data = await _client
          .from(Tables.postComments)
          .select('''
            *,
            author:profile!author_id(id, full_name, avatar_url),
            post:posts!inner(club_id)
            ''')
          .eq('posts.club_id', clubId)
          .order('created_at', ascending: false);

      return (data as List).map((e) => CommentModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> reportContent({
    required String reporterId,
    required ContentType contentType,
    required String targetId,
    required String reason,
    String? details,
  }) async {
    try {
      await _client.from(Tables.reports).insert({
        'reporter_id': reporterId,
        'content_type': contentType.value,
        'target_id': targetId,
        'reason': reason,
        'details': details,
        'status': ReportStatus.pending.value,
      });
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Pins or unpins a post (for members-only posts).
  Future<void> togglePinPost({
    required String postId,
    required bool pin,
  }) async {
    try {
      await _client
          .from(Tables.posts)
          .update({'is_pinned': pin})
          .eq('id', postId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> updatePostModerationStatus({
    required String postId,
    required ModerationStatus status,
  }) async {
    try {
      await _client
          .from(Tables.posts)
          .update({'moderation_status': status.value})
          .eq('id', postId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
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
