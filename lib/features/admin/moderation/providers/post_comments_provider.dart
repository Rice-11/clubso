import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../mobile/social/models/comment_model.dart';
import '../../../mobile/social/repositories/social_repository.dart';

final postCommentsProvider =
    FutureProvider.autoDispose.family<List<CommentModel>, String>(
  (ref, postId) => SocialRepository.instance.getComments(postId),
);
