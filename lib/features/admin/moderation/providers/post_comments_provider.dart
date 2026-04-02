/// Provider for fetching comments on a specific post — used by [PostDetailsDialog].
///
/// Reuses [SocialRepository.getComments] which joins the profile table for
/// author name and avatar. Pass the post ID as the family argument.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mobile/social/models/comment_model.dart';
import '../../../mobile/social/repositories/social_repository.dart';

/// Fetches all visible comments for a given [postId].
///
/// Auto-disposes when the dialog is closed, preventing stale cache entries.
final postCommentsProvider =
    FutureProvider.autoDispose.family<List<CommentModel>, String>(
  (ref, postId) => SocialRepository.instance.getComments(postId),
);
