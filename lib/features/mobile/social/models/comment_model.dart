import 'package:flutter/foundation.dart';

import 'post_model.dart';

@immutable
class CommentModel {
  const CommentModel({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.content,
    this.moderationStatus = ModerationStatus.clean,
    this.isHidden = false,
    required this.createdAt,
    // Joined
    this.authorName,
    this.authorAvatarUrl,
  });

  final String id;
  final String postId;
  final String authorId;
  final String content;
  final ModerationStatus moderationStatus;
  final bool isHidden;
  final DateTime createdAt;

  // Joined from profile
  final String? authorName;
  final String? authorAvatarUrl;

  /// Students can delete their own comment within 5 minutes of posting.
  bool canDelete(String currentProfileId) {
    if (authorId != currentProfileId) return false;
    return DateTime.now().difference(createdAt).inMinutes < 5;
  }

  bool get isVisible => !isHidden && moderationStatus.isVisible;

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>?;

    return CommentModel(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      authorId: json['author_id'] as String,
      content: json['content'] as String? ?? '',
      moderationStatus: ModerationStatus.fromString(
          json['moderation_status'] as String? ?? 'approved'),
      isHidden: json['is_hidden'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      authorName:
          json['author_name'] as String? ?? author?['full_name'] as String?,
      authorAvatarUrl: json['author_avatar_url'] as String? ??
          author?['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'post_id': postId,
        'author_id': authorId,
        'content': content,
        'moderation_status': moderationStatus.value,
        'is_hidden': isHidden,
        'created_at': createdAt.toIso8601String(),
      };

  CommentModel copyWith({
    String? id,
    String? postId,
    String? authorId,
    String? content,
    ModerationStatus? moderationStatus,
    bool? isHidden,
    DateTime? createdAt,
    String? authorName,
    String? authorAvatarUrl,
  }) {
    return CommentModel(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      authorId: authorId ?? this.authorId,
      content: content ?? this.content,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      isHidden: isHidden ?? this.isHidden,
      createdAt: createdAt ?? this.createdAt,
      authorName: authorName ?? this.authorName,
      authorAvatarUrl: authorAvatarUrl ?? this.authorAvatarUrl,
    );
  }
}
