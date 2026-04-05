/// Social feature state management for CLUBSO mobile app.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/errors.dart';
import '../../../../edge/tflite_moderator/moderator.dart';
import '../models/comment_model.dart';
import '../models/post_model.dart';
import '../repositories/social_repository.dart';

// ─────────────────────────────────────────
// Feed
// ─────────────────────────────────────────

class FeedState {
  const FeedState({
    this.posts = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.page = 0,
    this.hasMore = true,
    this.memberClubIds = const [],
  });

  final List<PostModel> posts;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final int page;
  final bool hasMore;

  /// Club IDs the current user is an active member of. Used to include
  /// private posts from joined clubs while hiding others.
  final List<String> memberClubIds;

  FeedState copyWith({
    List<PostModel>? posts,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    int? page,
    bool? hasMore,
    List<String>? memberClubIds,
  }) {
    return FeedState(
      posts: posts ?? this.posts,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      memberClubIds: memberClubIds ?? this.memberClubIds,
    );
  }
}

final feedProvider = NotifierProvider<FeedNotifier, FeedState>(
  FeedNotifier.new,
);

class FeedNotifier extends Notifier<FeedState> {
  SocialRepository get _repo => SocialRepository.instance;

  static const int _pageSize = 20;

  @override
  FeedState build() => const FeedState();

  /// Loads the first page of the feed for [universityId].
  ///
  /// Fetches club posts and university announcements in parallel, then merges
  /// them — sticky/pinned items first, rest sorted newest-first.
  Future<void> load(
    String universityId, {
    List<String> memberClubIds = const [],
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      memberClubIds: memberClubIds,
    );
    try {
      // Club posts are the primary feed — fetch them first.
      final clubPosts = await _repo.getFeed(
        universityId: universityId,
        memberClubIds: memberClubIds,
        page: 0,
        pageSize: _pageSize,
      );

      // Announcements are fail-open: if they fail for any reason (DB schema
      // mismatch, RLS, etc.) the main feed still shows normally.
      List<PostModel> announcements = [];
      try {
        announcements = await _repo.getUniversityAnnouncements();
      } catch (_) {}

      // Merge: sticky/pinned items float to the top, rest by created_at desc.
      final merged = [...announcements, ...clubPosts];
      merged.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        return b.createdAt.compareTo(a.createdAt);
      });

      state = state.copyWith(
        isLoading: false,
        posts: merged,
        page: 0,
        hasMore: clubPosts.length == _pageSize,
      );
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  /// Appends the next page of posts. Reuses the stored [memberClubIds].
  Future<void> loadMore(String universityId) async {
    if (!state.hasMore || state.isLoadingMore) return;

    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = state.page + 1;
      final posts = await _repo.getFeed(
        universityId: universityId,
        memberClubIds: state.memberClubIds,
        page: nextPage,
        pageSize: _pageSize,
      );
      state = state.copyWith(
        isLoadingMore: false,
        posts: [...state.posts, ...posts],
        page: nextPage,
        hasMore: posts.length == _pageSize,
      );
    } on AppException catch (e) {
      state = state.copyWith(isLoadingMore: false, errorMessage: e.message);
    }
  }

  /// Optimistically removes a deleted post from the list.
  void removePost(String postId) {
    state = state.copyWith(
      posts: state.posts.where((p) => p.id != postId).toList(),
    );
  }

  /// Updates the poll options for [postId] after a vote is cast.
  /// Called by [PollVoteSection] after a successful `cast_poll_vote` RPC.
  void updatePollVote(String postId, List<PollOption> updatedOptions) {
    state = state.copyWith(
      posts: state.posts.map((p) {
        if (p.id == postId) return p.copyWith(pollOptions: updatedOptions);
        return p;
      }).toList(),
    );
  }
}

// ─────────────────────────────────────────
// Post detail
// ─────────────────────────────────────────

final postDetailProvider = FutureProvider.family<PostModel, String>((
  ref,
  postId,
) {
  return SocialRepository.instance.getPost(postId);
});

// ─────────────────────────────────────────
// Comments
// ─────────────────────────────────────────

class CommentsState {
  const CommentsState({
    this.comments = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final List<CommentModel> comments;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  CommentsState copyWith({
    List<CommentModel>? comments,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CommentsState(
      comments: comments ?? this.comments,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final commentsProvider = NotifierProvider<CommentsNotifier, CommentsState>(
  CommentsNotifier.new,
);

class CommentsNotifier extends Notifier<CommentsState> {
  SocialRepository get _repo => SocialRepository.instance;

  @override
  CommentsState build() => const CommentsState();

  Future<void> load(String postId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final comments = await _repo.getComments(postId);
      state = state.copyWith(isLoading: false, comments: comments);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<bool> addComment({
    required String postId,
    required String authorId,
    required String content,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final modResult = await Moderator.moderateText(content);
      if (!modResult.isApproved) {
        state = state.copyWith(
          isSubmitting: false,
          errorMessage:
              'Your comment couldn\'t be posted. Please review the content and try again.',
        );
        return false;
      }

      final comment = await _repo.addComment(
        postId: postId,
        authorId: authorId,
        content: content,
      );
      state = state.copyWith(
        isSubmitting: false,
        comments: [...state.comments, comment],
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> hideComment(String commentId) async {
    try {
      await _repo.hideComment(commentId);
      state = state.copyWith(
        comments: state.comments.where((c) => c.id != commentId).toList(),
      );
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }

  /// Permanently deletes a comment (author self-deletion within 5 min).
  Future<void> deleteComment(String commentId) async {
    try {
      await _repo.deleteComment(commentId);
      state = state.copyWith(
        comments: state.comments.where((c) => c.id != commentId).toList(),
      );
    } on AppException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }
}

// ─────────────────────────────────────────
// Create post
// ─────────────────────────────────────────

class CreatePostState {
  const CreatePostState({
    this.isLoading = false,
    this.errorMessage,
    this.isSuccess = false,
  });

  final bool isLoading;
  final String? errorMessage;
  final bool isSuccess;

  CreatePostState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isSuccess,
  }) {
    return CreatePostState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

final createPostProvider =
    NotifierProvider<CreatePostNotifier, CreatePostState>(
      CreatePostNotifier.new,
    );

class CreatePostNotifier extends Notifier<CreatePostState> {
  SocialRepository get _repo => SocialRepository.instance;

  @override
  CreatePostState build() => const CreatePostState();

  Future<PostModel?> create({
    required String clubId,
    required String postedById,
    required String universityId,
    required PostType postType,
    required String caption,
    PostVisibility visibility = PostVisibility.public,
    File? imageFile,
    List<File>? galleryFiles,
    String? contentJson,
    bool isPinned = false,
    PostAspectRatio? aspectRatio,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      // ── Moderation ──────────────────────────────────────────────
      // Check caption text (+ poll option JSON if present).
      final textToCheck = contentJson != null
          ? '$caption\n$contentJson'
          : caption;
      final textResult = await Moderator.moderateText(textToCheck);
      if (!textResult.isApproved) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Your post couldn\'t be submitted. Please review the content and try again.',
        );
        return null;
      }

      String? imageUrl;

      // For gallery posts, scan each image then upload all.
      if (postType == PostType.gallery &&
          galleryFiles != null &&
          galleryFiles.isNotEmpty) {
        for (final file in galleryFiles) {
          final imgResult = await Moderator.scanImage(file);
          if (!imgResult.isApproved) {
            state = state.copyWith(
              isLoading: false,
              errorMessage:
                  'One or more images couldn\'t be uploaded. Please choose different images.',
            );
            return null;
          }
        }
        final urls = <String>[];
        for (final file in galleryFiles) {
          final tempId = const Uuid().v4();
          final url = await _repo.uploadPostImage(postId: tempId, file: file);
          urls.add(url);
        }
        imageUrl = urls.first; // Cover image
        contentJson = jsonEncode({'images': urls});
      } else if (imageFile != null) {
        final imgResult = await Moderator.scanImage(imageFile);
        if (!imgResult.isApproved) {
          state = state.copyWith(
            isLoading: false,
            errorMessage:
                'This image couldn\'t be uploaded. Please choose a different image.',
          );
          return null;
        }
        final tempId = const Uuid().v4();
        imageUrl = await _repo.uploadPostImage(postId: tempId, file: imageFile);
      }
      // ── End moderation ──────────────────────────────────────────

      // Inject aspect_ratio into the content JSON blob when set.
      // Polls never carry an aspect ratio.
      if (aspectRatio != null && postType != PostType.poll) {
        if (contentJson != null) {
          final map = jsonDecode(contentJson) as Map<String, dynamic>;
          map['aspect_ratio'] = aspectRatio.value;
          contentJson = jsonEncode(map);
        } else {
          contentJson = jsonEncode({'aspect_ratio': aspectRatio.value});
        }
      }

      final post = await _repo.createPost(
        clubId: clubId,
        postedById: postedById,
        universityId: universityId,
        postType: postType,
        caption: caption,
        visibility: visibility,
        imageUrl: imageUrl,
        contentJson: contentJson,
        isPinned: isPinned,
      );
      state = state.copyWith(isLoading: false, isSuccess: true);
      return post;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    }
  }
}

// ─────────────────────────────────────────
// Club feed (posts for a specific club)
// ─────────────────────────────────────────

/// Family key: `(clubId, isMember)`.
/// Pass `isMember: true` when the viewer has an active membership so that
/// private posts are included. Non-members only see public posts.
final clubFeedProvider = FutureProvider.family<List<PostModel>, (String, bool)>(
  (ref, params) {
    final (clubId, isMember) = params;
    return SocialRepository.instance.getClubFeed(
      clubId: clubId,
      isMember: isMember,
    );
  },
);

// ─────────────────────────────────────────
// Club comments moderation (leader)
// ─────────────────────────────────────────

final clubCommentsProvider = FutureProvider.family<List<CommentModel>, String>((
  ref,
  clubId,
) {
  return SocialRepository.instance.getClubComments(clubId);
});
