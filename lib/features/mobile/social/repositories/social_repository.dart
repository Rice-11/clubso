/// Social repository for CLUBSO mobile app.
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

/// Repository for posts, comments, reports, and social interactions.
class SocialRepository {
  SocialRepository._();
  static final SocialRepository instance = SocialRepository._();

  SupabaseClient get _client => SupabaseService.client;

  // ─────────────────────────────────────────
  // Feed
  // ─────────────────────────────────────────

  /// Returns the social feed for [universityId].
  ///
  /// Spec: Any student sees all **public** posts. Club members additionally
  /// see **private** posts from each club they belong to.
  /// [memberClubIds] — the IDs of clubs the current user is an active member of.
  Future<List<PostModel>> getFeed({
    required String universityId,
    List<String> memberClubIds = const [],
    int page = 0,
    int pageSize = 20,
  }) async {
    try {
      // Build OR filter: public posts OR private posts from joined clubs.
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

  /// Returns university-wide announcements (posts with no club scope).
  ///
  /// These are created by admins via [AdminContentService] — they have
  /// `club_id IS NULL`. Uses a minimal query to avoid referencing optional
  /// columns (`status`, `is_sticky`) that may not exist on all DB versions.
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

  /// Returns posts for a specific [clubId].
  ///
  /// Spec: Non-members see only **public** posts. Members see all posts.
  /// Pass [isMember] = true when the viewer has an active membership.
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

      // Non-members only see public posts.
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

  /// Returns all pinned posts for [clubId], titles only (for the pin dialog).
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

  /// Returns a single post by [postId].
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

  // ─────────────────────────────────────────
  // Create Post
  // ─────────────────────────────────────────

  /// Creates a new post.
  ///
  /// For gallery posts, [contentJson] stores additional image URLs as JSON.
  /// For poll posts, [contentJson] stores poll options as JSON.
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

  /// Uploads an image for a post and returns the public URL.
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

  /// Deletes a post. Only the author can delete within 5 minutes.
  Future<void> deletePost(String postId) async {
    try {
      await _client.from(Tables.posts).delete().eq('id', postId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Likes
  // ─────────────────────────────────────────

  // ─────────────────────────────────────────
  // Poll voting
  // ─────────────────────────────────────────

  /// Atomically casts a vote on poll post [postId] for [optionIndex].
  ///
  /// Calls the `cast_poll_vote` RPC which increments the vote count in the
  /// post's JSON content and records the vote in `post_votes`.
  /// Idempotent: re-voting returns current options unchanged.
  /// Returns the updated [PollOption] list reflecting server-side counts.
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

  /// Returns the option index the user voted for, or `null` if not voted.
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

  /// Increments like count for [postId].
  Future<void> likePost(String postId) async {
    try {
      await _client.rpc('increment_post_likes', params: {'post_id': postId});
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Decrements like count for [postId] (floors at 0).
  Future<void> unlikePost(String postId) async {
    try {
      await _client.rpc('decrement_post_likes', params: {'post_id': postId});
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Comments
  // ─────────────────────────────────────────

  /// Returns comments for [postId].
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

  /// Adds a comment to [postId].
  Future<CommentModel> addComment({
    required String postId,
    required String authorId,
    required String content,
  }) async {
    try {
      // Resolve profile_id → student.id (required FK)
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

  /// Deletes a comment (author self-deletion within 5 minutes).
  Future<void> deleteComment(String commentId) async {
    try {
      await _client.from(Tables.postComments).delete().eq('id', commentId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Hides a comment (moderation action).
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

  /// Returns all comments for a club's posts (leader moderation view).
  Future<List<CommentModel>> getClubComments(String clubId) async {
    try {
      // post_comments.author_id → profile.id (FK hint needed)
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

  // ─────────────────────────────────────────
  // Reports
  // ─────────────────────────────────────────

  /// Submits a report for a post or comment.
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

  /// Pins or unpins a post. Only applicable to members-only posts.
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

  /// Updates the moderation status of a post (leader or admin).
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
