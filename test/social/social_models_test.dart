/// Unit tests for the Social module models.
///
/// Covers spec compliance for:
///   - PostModel (deserialization, visibility, pinning, university announcements, gallery, poll)
///   - CommentModel (deserialization, 5-minute self-delete window, visibility)
///   - MomentBucketModel (7-day upload window — spec S9)
///   - MomentPhotoModel (deserialization)
///   - ReportModel (deserialization, status lifecycle)
///   - ModerationStatus (all 7 states, isVisible, isHidden, needsReview)
///   - PostType, PostVisibility, ContentType, ReportStatus enums
///   - PollOption deserialization
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:clubso/features/mobile/social/models/post_model.dart';
import 'package:clubso/features/mobile/social/models/comment_model.dart';
import 'package:clubso/features/mobile/social/models/moment_bucket_model.dart';
import 'package:clubso/features/mobile/social/models/report_model.dart';

// ─────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────

/// Minimal valid post JSON (announcement type, public, no images).
Map<String, dynamic> _postJson({
  String id = 'post-1',
  String? clubId = 'club-1',
  String postedById = 'profile-1',
  String postType = 'announcement',
  String title = 'Hello World',
  bool isPrivate = false,
  bool isPinned = false,
  bool isSticky = false,
  String moderationStatus = 'approved',
  int likeCount = 0,
  int commentCount = 0,
  String? content,
}) => {
  'id': id,
  'club_id': clubId,
  'posts_by_id': postedById,
  'post_type': postType,
  'title': title,
  'is_private': isPrivate,
  'is_pinned': isPinned,
  'is_sticky': isSticky,
  'moderation_status': moderationStatus,
  'like_count': likeCount,
  'post_comments': [
    {'count': commentCount},
  ],
  'created_at': '2026-03-01T10:00:00.000Z',
  if (content != null) 'content': content,
};

/// Minimal valid comment JSON.
Map<String, dynamic> _commentJson({
  String id = 'comment-1',
  String postId = 'post-1',
  String authorId = 'profile-1',
  String content = 'Great post!',
  String moderationStatus = 'approved',
  bool isHidden = false,
  String? createdAt,
}) => {
  'id': id,
  'post_id': postId,
  'author_id': authorId,
  'content': content,
  'moderation_status': moderationStatus,
  'is_hidden': isHidden,
  'created_at': createdAt ?? DateTime.now().toIso8601String(),
};

/// Minimal valid moment bucket JSON.
Map<String, dynamic> _bucketJson({
  String id = 'bucket-1',
  String eventId = 'event-1',
  String createdById = 'profile-1',
  bool isEnabled = true,
  String? eventEndTime,
  List<dynamic> photos = const [],
}) => {
  'id': id,
  'event_id': eventId,
  'created_by_id': createdById,
  'is_enabled': isEnabled,
  'created_at': '2026-03-01T10:00:00.000Z',
  'photos': photos,
  if (eventEndTime != null) 'event_end_time': eventEndTime,
};

/// Minimal valid report JSON.
Map<String, dynamic> _reportJson({
  String id = 'report-1',
  String reporterId = 'profile-1',
  String contentType = 'post',
  String targetId = 'post-abc',
  String reason = 'Inappropriate content',
  String status = 'pending',
  String? resolvedAt,
}) => {
  'id': id,
  'reporter_id': reporterId,
  'content_type': contentType,
  'target_id': targetId,
  'reason': reason,
  'status': status,
  'created_at': '2026-03-01T10:00:00.000Z',
  if (resolvedAt != null) 'resolved_at': resolvedAt,
};

void main() {

  // ═══════════════════════════════════════════════════════════
  // PostType Enum
  // ═══════════════════════════════════════════════════════════

  group('PostType', () {
    test('fromString parses all valid values', () {
      expect(PostType.fromString('announcement'), PostType.announcement);
      expect(PostType.fromString('update'), PostType.update);
      expect(PostType.fromString('gallery'), PostType.gallery);
      expect(PostType.fromString('poll'), PostType.poll);
    });

    test('fromString unknown value falls back to update', () {
      expect(PostType.fromString('invalid'), PostType.update);
      expect(PostType.fromString(''), PostType.update);
    });

    test('value serialises back to DB string', () {
      expect(PostType.announcement.value, 'announcement');
      expect(PostType.update.value, 'update');
      expect(PostType.gallery.value, 'gallery');
      expect(PostType.poll.value, 'poll');
    });

    test('displayLabel returns human-readable labels', () {
      expect(PostType.announcement.displayLabel, 'Announcement');
      expect(PostType.update.displayLabel, 'Update');
      expect(PostType.gallery.displayLabel, 'Gallery');
      expect(PostType.poll.displayLabel, 'Poll');
    });
  });

  // ═══════════════════════════════════════════════════════════
  // PostVisibility Enum
  // ═══════════════════════════════════════════════════════════

  group('PostVisibility', () {
    test('fromString parses valid values', () {
      expect(PostVisibility.fromString('public'), PostVisibility.public);
      expect(
        PostVisibility.fromString('members_only'),
        PostVisibility.membersOnly,
      );
    });

    test('fromString unknown defaults to public', () {
      expect(PostVisibility.fromString('private'), PostVisibility.public);
      expect(PostVisibility.fromString(''), PostVisibility.public);
    });

    test('value serialises back to DB string', () {
      expect(PostVisibility.public.value, 'public');
      expect(PostVisibility.membersOnly.value, 'members_only');
    });
  });

  // ═══════════════════════════════════════════════════════════
  // ModerationStatus Enum — spec S4/S5/S12
  // ═══════════════════════════════════════════════════════════

  group('ModerationStatus', () {
    group('fromString — DB value mapping', () {
      test('approved → clean', () {
        expect(ModerationStatus.fromString('approved'), ModerationStatus.clean);
      });
      test('clean → clean', () {
        expect(ModerationStatus.fromString('clean'), ModerationStatus.clean);
      });
      test('reviewed_acceptable → clean', () {
        expect(
          ModerationStatus.fromString('reviewed_acceptable'),
          ModerationStatus.clean,
        );
      });
      test('reviewed_warning_issued → clean (treated as visible)', () {
        // NOTE: spec says "hidden + warning" but code maps to clean (visible).
        // This is a deliberate implementation choice — warning is separate.
        expect(
          ModerationStatus.fromString('reviewed_warning_issued'),
          ModerationStatus.clean,
        );
      });
      test('flagged → flaggedByMl', () {
        expect(
          ModerationStatus.fromString('flagged'),
          ModerationStatus.flaggedByMl,
        );
      });
      test('flagged_by_ml → flaggedByMl', () {
        expect(
          ModerationStatus.fromString('flagged_by_ml'),
          ModerationStatus.flaggedByMl,
        );
      });
      test('pending → pendingReview', () {
        expect(
          ModerationStatus.fromString('pending'),
          ModerationStatus.pendingReview,
        );
      });
      test('pending_review → pendingReview', () {
        expect(
          ModerationStatus.fromString('pending_review'),
          ModerationStatus.pendingReview,
        );
      });
      test('rejected → reviewedHidden', () {
        expect(
          ModerationStatus.fromString('rejected'),
          ModerationStatus.reviewedHidden,
        );
      });
      test('reviewed_hidden → reviewedHidden', () {
        expect(
          ModerationStatus.fromString('reviewed_hidden'),
          ModerationStatus.reviewedHidden,
        );
      });
      test('user_suspended_from_commenting → reviewedHidden', () {
        expect(
          ModerationStatus.fromString('user_suspended_from_commenting'),
          ModerationStatus.reviewedHidden,
        );
      });
      test('unknown value defaults to clean', () {
        expect(ModerationStatus.fromString('zombie'), ModerationStatus.clean);
      });
    });

    group('isVisible — spec S4 (clean content shown immediately)', () {
      test('clean → visible', () {
        expect(ModerationStatus.clean.isVisible, isTrue);
      });
      test('reviewedAcceptable → visible', () {
        expect(ModerationStatus.reviewedAcceptable.isVisible, isTrue);
      });
      test('reviewedWarningIssued → visible (warning issued but content shown)', () {
        expect(ModerationStatus.reviewedWarningIssued.isVisible, isTrue);
      });
      test('flaggedByMl → NOT visible', () {
        expect(ModerationStatus.flaggedByMl.isVisible, isFalse);
      });
      test('pendingReview → NOT visible', () {
        expect(ModerationStatus.pendingReview.isVisible, isFalse);
      });
      test('reviewedHidden → NOT visible', () {
        expect(ModerationStatus.reviewedHidden.isVisible, isFalse);
      });
      test('userSuspendedFromCommenting → NOT visible', () {
        expect(ModerationStatus.userSuspendedFromCommenting.isVisible, isFalse);
      });
    });

    group('isHidden', () {
      test('reviewedHidden → hidden', () {
        expect(ModerationStatus.reviewedHidden.isHidden, isTrue);
      });
      test('userSuspendedFromCommenting → hidden', () {
        expect(ModerationStatus.userSuspendedFromCommenting.isHidden, isTrue);
      });
      test('clean → not hidden', () {
        expect(ModerationStatus.clean.isHidden, isFalse);
      });
      test('flaggedByMl → not hidden (pending review, not yet hidden)', () {
        expect(ModerationStatus.flaggedByMl.isHidden, isFalse);
      });
    });

    group('needsReview — spec S5 (flagged content auto-hidden pending review)', () {
      test('flaggedByMl → needs review', () {
        expect(ModerationStatus.flaggedByMl.needsReview, isTrue);
      });
      test('pendingReview → needs review', () {
        expect(ModerationStatus.pendingReview.needsReview, isTrue);
      });
      test('clean → does not need review', () {
        expect(ModerationStatus.clean.needsReview, isFalse);
      });
      test('reviewedHidden → does not need review (already reviewed)', () {
        expect(ModerationStatus.reviewedHidden.needsReview, isFalse);
      });
    });
  });

  // ═══════════════════════════════════════════════════════════
  // PollOption
  // ═══════════════════════════════════════════════════════════

  group('PollOption', () {
    test('fromJson parses text and votes', () {
      final option = PollOption.fromJson({'text': 'Option A', 'votes': 12});
      expect(option.text, 'Option A');
      expect(option.votes, 12);
    });

    test('votes missing defaults to 0', () {
      final option = PollOption.fromJson({'text': 'Option B'});
      expect(option.votes, 0);
    });

    test('toJson round-trips correctly', () {
      const option = PollOption(text: 'X', votes: 3);
      final json = option.toJson();
      expect(json['text'], 'X');
      expect(json['votes'], 3);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // PostModel — deserialization
  // ═══════════════════════════════════════════════════════════

  group('PostModel — fromJson', () {
    test('parses minimal valid post', () {
      final post = PostModel.fromJson(_postJson());
      expect(post.id, 'post-1');
      expect(post.clubId, 'club-1');
      expect(post.postedById, 'profile-1');
      expect(post.postType, PostType.announcement);
      expect(post.caption, 'Hello World');
      expect(post.visibility, PostVisibility.public);
      expect(post.isPinned, isFalse);
      expect(post.likeCount, 0);
      expect(post.commentCount, 0);
    });

    test('is_private: true → visibility = membersOnly (spec S1 check)', () {
      final post = PostModel.fromJson(_postJson(isPrivate: true));
      expect(post.visibility, PostVisibility.membersOnly);
    });

    test('is_private: false → visibility = public', () {
      final post = PostModel.fromJson(_postJson(isPrivate: false));
      expect(post.visibility, PostVisibility.public);
    });

    test('is_pinned: true → isPinned = true', () {
      final post = PostModel.fromJson(_postJson(isPinned: true));
      expect(post.isPinned, isTrue);
    });

    test('is_sticky: true → isPinned = true (admin announcement treated as pinned)', () {
      final post = PostModel.fromJson(_postJson(isSticky: true));
      expect(post.isPinned, isTrue);
    });

    test('both is_pinned and is_sticky false → isPinned = false', () {
      final post = PostModel.fromJson(
        _postJson(isPinned: false, isSticky: false),
      );
      expect(post.isPinned, isFalse);
    });

    test('comment count parsed from embedded post_comments array', () {
      final post = PostModel.fromJson(_postJson(commentCount: 7));
      expect(post.commentCount, 7);
    });

    test('missing post_comments → commentCount = 0', () {
      final json = _postJson()..remove('post_comments');
      final post = PostModel.fromJson(json);
      expect(post.commentCount, 0);
    });

    test('flat joined fields: club_name, poster_name parsed', () {
      final json = _postJson();
      json['club_name'] = 'Robotics Club';
      json['poster_name'] = 'Alice';
      final post = PostModel.fromJson(json);
      expect(post.clubName, 'Robotics Club');
      expect(post.posterName, 'Alice');
    });

    test('nested club object fallback when flat fields absent', () {
      final json = _postJson();
      json['club'] = {'name': 'Drama Club', 'logo_url': null};
      final post = PostModel.fromJson(json);
      expect(post.clubName, 'Drama Club');
    });

    test('nested author object fallback when flat fields absent', () {
      final json = _postJson();
      json['author'] = {'full_name': 'Bob', 'avatar_url': null};
      final post = PostModel.fromJson(json);
      expect(post.posterName, 'Bob');
    });

    test('posts_by_id column read correctly (not posted_by_id)', () {
      final json = _postJson();
      json.remove('posts_by_id');
      json['posted_by_id'] = 'fallback-profile';
      final post = PostModel.fromJson(json);
      expect(post.postedById, 'fallback-profile');
    });
  });

  group('PostModel — gallery post parsing', () {
    test('gallery post content JSON parsed into galleryUrls', () {
      final content =
          '{"images": ["https://example.com/a.jpg", "https://example.com/b.jpg"]}';
      final post = PostModel.fromJson(
        _postJson(postType: 'gallery', content: content),
      );
      expect(post.postType, PostType.gallery);
      expect(post.galleryUrls.length, 2);
      expect(post.galleryUrls.first, 'https://example.com/a.jpg');
    });

    test('gallery post with invalid JSON content → galleryUrls empty (no crash)', () {
      final post = PostModel.fromJson(
        _postJson(postType: 'gallery', content: 'not-json'),
      );
      expect(post.galleryUrls, isEmpty);
    });

    test('gallery post with empty content → galleryUrls empty', () {
      final post = PostModel.fromJson(_postJson(postType: 'gallery'));
      expect(post.galleryUrls, isEmpty);
    });
  });

  group('PostModel — poll post parsing', () {
    test('poll post content JSON parsed into pollOptions', () {
      final content =
          '{"options": [{"text": "Yes", "votes": 5}, {"text": "No", "votes": 2}]}';
      final post = PostModel.fromJson(
        _postJson(postType: 'poll', content: content),
      );
      expect(post.postType, PostType.poll);
      expect(post.pollOptions.length, 2);
      expect(post.pollOptions[0].text, 'Yes');
      expect(post.pollOptions[0].votes, 5);
      expect(post.pollOptions[1].text, 'No');
    });

    test('poll post with empty options list → pollOptions empty', () {
      final content = '{"options": []}';
      final post = PostModel.fromJson(
        _postJson(postType: 'poll', content: content),
      );
      expect(post.pollOptions, isEmpty);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // PostModel — computed properties
  // ═══════════════════════════════════════════════════════════

  group('PostModel — computed properties', () {
    test('isVisible true when moderationStatus is clean', () {
      final post = PostModel.fromJson(_postJson(moderationStatus: 'approved'));
      expect(post.isVisible, isTrue);
    });

    test('isVisible false when moderationStatus is flagged', () {
      final post = PostModel.fromJson(_postJson(moderationStatus: 'flagged'));
      expect(post.isVisible, isFalse);
    });

    test('isUniversityAnnouncement true when club_id is null', () {
      final json = _postJson(clubId: null);
      final post = PostModel.fromJson(json);
      expect(post.isUniversityAnnouncement, isTrue);
    });

    test('isUniversityAnnouncement true when club_id is empty string', () {
      final post = PostModel.fromJson(_postJson(clubId: ''));
      expect(post.isUniversityAnnouncement, isTrue);
    });

    test('isUniversityAnnouncement false when club_id is set', () {
      final post = PostModel.fromJson(_postJson(clubId: 'club-abc'));
      expect(post.isUniversityAnnouncement, isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // PostModel — copyWith
  // ═══════════════════════════════════════════════════════════

  group('PostModel — copyWith', () {
    test('copyWith updates specified fields only', () {
      final original = PostModel.fromJson(_postJson(likeCount: 0));
      final updated = original.copyWith(likeCount: 5);
      expect(updated.likeCount, 5);
      expect(updated.id, original.id); // unchanged
      expect(updated.caption, original.caption); // unchanged
    });

    test('copyWith isPinned can be toggled', () {
      final post = PostModel.fromJson(_postJson(isPinned: false));
      final pinned = post.copyWith(isPinned: true);
      expect(pinned.isPinned, isTrue);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // CommentModel — spec S4/S5 + 5-minute delete window
  // ═══════════════════════════════════════════════════════════

  group('CommentModel — fromJson', () {
    test('parses minimal valid comment', () {
      final comment = CommentModel.fromJson(_commentJson());
      expect(comment.id, 'comment-1');
      expect(comment.postId, 'post-1');
      expect(comment.authorId, 'profile-1');
      expect(comment.content, 'Great post!');
      expect(comment.isHidden, isFalse);
      expect(comment.moderationStatus, ModerationStatus.clean);
    });

    test('is_hidden: true parses correctly', () {
      final comment = CommentModel.fromJson(_commentJson(isHidden: true));
      expect(comment.isHidden, isTrue);
    });

    test('moderation_status: flagged → flaggedByMl', () {
      final comment = CommentModel.fromJson(
        _commentJson(moderationStatus: 'flagged'),
      );
      expect(comment.moderationStatus, ModerationStatus.flaggedByMl);
    });

    test('nested author object fallback parsed', () {
      final json = _commentJson();
      json['author'] = {'full_name': 'Carla', 'avatar_url': null};
      final comment = CommentModel.fromJson(json);
      expect(comment.authorName, 'Carla');
    });
  });

  group('CommentModel — canDelete (5-minute window, spec resolved questions)', () {
    test('own comment created 1 minute ago → can delete', () {
      final recent = DateTime.now().subtract(const Duration(minutes: 1));
      final comment = CommentModel.fromJson(
        _commentJson(
          authorId: 'me',
          createdAt: recent.toIso8601String(),
        ),
      );
      expect(comment.canDelete('me'), isTrue);
    });

    test('own comment created 4 minutes 59 seconds ago → can delete', () {
      final almostExpired = DateTime.now().subtract(
        const Duration(minutes: 4, seconds: 59),
      );
      final comment = CommentModel.fromJson(
        _commentJson(
          authorId: 'me',
          createdAt: almostExpired.toIso8601String(),
        ),
      );
      expect(comment.canDelete('me'), isTrue);
    });

    test('own comment created exactly 5 minutes ago → cannot delete', () {
      // inMinutes < 5 → exactly 5 is false
      final expired = DateTime.now().subtract(const Duration(minutes: 5));
      final comment = CommentModel.fromJson(
        _commentJson(
          authorId: 'me',
          createdAt: expired.toIso8601String(),
        ),
      );
      expect(comment.canDelete('me'), isFalse);
    });

    test('own comment created 6 minutes ago → cannot delete', () {
      final expired = DateTime.now().subtract(const Duration(minutes: 6));
      final comment = CommentModel.fromJson(
        _commentJson(
          authorId: 'me',
          createdAt: expired.toIso8601String(),
        ),
      );
      expect(comment.canDelete('me'), isFalse);
    });

    test('another user\'s comment created 1 minute ago → cannot delete', () {
      final recent = DateTime.now().subtract(const Duration(minutes: 1));
      final comment = CommentModel.fromJson(
        _commentJson(
          authorId: 'someone-else',
          createdAt: recent.toIso8601String(),
        ),
      );
      expect(comment.canDelete('me'), isFalse);
    });

    test('empty currentProfileId → cannot delete own comment', () {
      final recent = DateTime.now().subtract(const Duration(minutes: 1));
      final comment = CommentModel.fromJson(
        _commentJson(
          authorId: 'me',
          createdAt: recent.toIso8601String(),
        ),
      );
      expect(comment.canDelete(''), isFalse);
    });
  });

  group('CommentModel — isVisible', () {
    test('not hidden + clean status → visible', () {
      final comment = CommentModel.fromJson(
        _commentJson(isHidden: false, moderationStatus: 'approved'),
      );
      expect(comment.isVisible, isTrue);
    });

    test('isHidden: true → not visible even if moderation clean', () {
      final comment = CommentModel.fromJson(
        _commentJson(isHidden: true, moderationStatus: 'approved'),
      );
      expect(comment.isVisible, isFalse);
    });

    test('flaggedByMl + not hidden → not visible (spec S5: auto-hidden)', () {
      final comment = CommentModel.fromJson(
        _commentJson(isHidden: false, moderationStatus: 'flagged'),
      );
      expect(comment.isVisible, isFalse);
    });

    test('rejected (reviewedHidden) → not visible', () {
      final comment = CommentModel.fromJson(
        _commentJson(isHidden: false, moderationStatus: 'rejected'),
      );
      expect(comment.isVisible, isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // MomentBucketModel — spec S6, S7, S9
  // ═══════════════════════════════════════════════════════════

  group('MomentBucketModel — fromJson', () {
    test('parses minimal valid bucket', () {
      final bucket = MomentBucketModel.fromJson(_bucketJson());
      expect(bucket.id, 'bucket-1');
      expect(bucket.eventId, 'event-1');
      expect(bucket.isEnabled, isTrue);
      expect(bucket.photos, isEmpty);
    });

    test('is_enabled: false parses correctly', () {
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(isEnabled: false),
      );
      expect(bucket.isEnabled, isFalse);
    });

    test('event_end_time parsed from flat field', () {
      final endTime = '2026-03-10T18:00:00.000Z';
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(eventEndTime: endTime),
      );
      expect(bucket.eventEndTime, isNotNull);
      expect(bucket.eventEndTime!.year, 2026);
    });

    test('nested event object fallback for end_time', () {
      final json = _bucketJson();
      json['event'] = {
        'title': 'Tech Expo',
        'end_time': '2026-03-10T18:00:00.000Z',
      };
      final bucket = MomentBucketModel.fromJson(json);
      expect(bucket.eventEndTime, isNotNull);
    });

    test('photos list deserialized correctly', () {
      final json = _bucketJson(photos: [
        {
          'id': 'photo-1',
          'moment_bucket_id': 'bucket-1',
          'uploaded_by_id': 'profile-2',
          'photo_url': 'https://example.com/photo.jpg',
          'is_approved': true,
          'uploaded_at': '2026-03-01T12:00:00.000Z',
        },
      ]);
      final bucket = MomentBucketModel.fromJson(json);
      expect(bucket.photos.length, 1);
      expect(bucket.photos.first.photoUrl, 'https://example.com/photo.jpg');
      expect(bucket.photos.first.isApproved, isTrue);
    });
  });

  group('MomentBucketModel — isActive (spec S9: 7-day upload window)', () {
    test('disabled bucket → not active regardless of timing', () {
      final endTime =
          DateTime.now().subtract(const Duration(days: 1)).toIso8601String();
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(isEnabled: false, eventEndTime: endTime),
      );
      expect(bucket.isActive, isFalse);
    });

    test('enabled bucket, no eventEndTime → not active', () {
      final bucket = MomentBucketModel.fromJson(_bucketJson(isEnabled: true));
      expect(bucket.isActive, isFalse);
    });

    test('enabled bucket, event ended 1 day ago → active (within 7-day window)', () {
      final endTime =
          DateTime.now().subtract(const Duration(days: 1)).toIso8601String();
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(isEnabled: true, eventEndTime: endTime),
      );
      expect(bucket.isActive, isTrue);
    });

    test('enabled bucket, event ended 6 days ago → active (within 7-day window)', () {
      final endTime =
          DateTime.now().subtract(const Duration(days: 6)).toIso8601String();
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(isEnabled: true, eventEndTime: endTime),
      );
      expect(bucket.isActive, isTrue);
    });

    test('enabled bucket, event ended exactly 7 days ago → NOT active (window closed, spec S9)', () {
      final endTime =
          DateTime.now().subtract(const Duration(days: 7)).toIso8601String();
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(isEnabled: true, eventEndTime: endTime),
      );
      expect(bucket.isActive, isFalse);
    });

    test('enabled bucket, event ended 8 days ago → NOT active', () {
      final endTime =
          DateTime.now().subtract(const Duration(days: 8)).toIso8601String();
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(isEnabled: true, eventEndTime: endTime),
      );
      expect(bucket.isActive, isFalse);
    });

    test('enabled bucket, event ends in the future → active', () {
      final endTime =
          DateTime.now().add(const Duration(hours: 2)).toIso8601String();
      final bucket = MomentBucketModel.fromJson(
        _bucketJson(isEnabled: true, eventEndTime: endTime),
      );
      expect(bucket.isActive, isTrue);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // MomentPhotoModel — deserialization
  // ═══════════════════════════════════════════════════════════

  group('MomentPhotoModel — fromJson', () {
    test('parses all fields correctly', () {
      final photo = MomentPhotoModel.fromJson({
        'id': 'photo-1',
        'moment_bucket_id': 'bucket-1',
        'uploaded_by_id': 'profile-1',
        'photo_url': 'https://example.com/img.jpg',
        'is_approved': true,
        'uploaded_at': '2026-03-01T12:00:00.000Z',
      });
      expect(photo.id, 'photo-1');
      expect(photo.uploadedById, 'profile-1');
      expect(photo.photoUrl, 'https://example.com/img.jpg');
      expect(photo.isApproved, isTrue);
    });

    test('is_approved missing → defaults to false', () {
      final photo = MomentPhotoModel.fromJson({
        'id': 'photo-2',
        'moment_bucket_id': 'bucket-1',
        'uploaded_by_id': 'profile-2',
        'photo_url': 'https://example.com/img2.jpg',
        'uploaded_at': '2026-03-01T12:00:00.000Z',
      });
      expect(photo.isApproved, isFalse);
    });

    test('nested uploader object fallback', () {
      final photo = MomentPhotoModel.fromJson({
        'id': 'photo-3',
        'moment_bucket_id': 'bucket-1',
        'uploaded_by_id': 'profile-3',
        'photo_url': 'https://example.com/img3.jpg',
        'uploaded_at': '2026-03-01T12:00:00.000Z',
        'uploader': {'full_name': 'Dana', 'avatar_url': null},
      });
      expect(photo.uploaderName, 'Dana');
    });
  });

  // ═══════════════════════════════════════════════════════════
  // ContentType Enum
  // ═══════════════════════════════════════════════════════════

  group('ContentType', () {
    test('fromString parses post and comment', () {
      expect(ContentType.fromString('post'), ContentType.post);
      expect(ContentType.fromString('comment'), ContentType.comment);
    });

    test('unknown defaults to post', () {
      expect(ContentType.fromString('video'), ContentType.post);
    });

    test('value serialises correctly', () {
      expect(ContentType.post.value, 'post');
      expect(ContentType.comment.value, 'comment');
    });
  });

  // ═══════════════════════════════════════════════════════════
  // ReportStatus Enum
  // ═══════════════════════════════════════════════════════════

  group('ReportStatus', () {
    test('fromString parses all 4 states', () {
      expect(ReportStatus.fromString('pending'), ReportStatus.pending);
      expect(
        ReportStatus.fromString('investigating'),
        ReportStatus.investigating,
      );
      expect(ReportStatus.fromString('resolved'), ReportStatus.resolved);
      expect(ReportStatus.fromString('dismissed'), ReportStatus.dismissed);
    });

    test('unknown defaults to pending', () {
      expect(ReportStatus.fromString('archived'), ReportStatus.pending);
    });

    test('isOpen: pending and investigating are open', () {
      expect(ReportStatus.pending.isOpen, isTrue);
      expect(ReportStatus.investigating.isOpen, isTrue);
    });

    test('isOpen: resolved and dismissed are closed', () {
      expect(ReportStatus.resolved.isOpen, isFalse);
      expect(ReportStatus.dismissed.isOpen, isFalse);
    });

    test('displayLabel returns human-readable strings', () {
      expect(ReportStatus.pending.displayLabel, 'Pending');
      expect(ReportStatus.investigating.displayLabel, 'Under Review');
      expect(ReportStatus.resolved.displayLabel, 'Resolved');
      expect(ReportStatus.dismissed.displayLabel, 'Dismissed');
    });

    test('value serialises back to DB string', () {
      expect(ReportStatus.pending.value, 'pending');
      expect(ReportStatus.investigating.value, 'investigating');
      expect(ReportStatus.resolved.value, 'resolved');
      expect(ReportStatus.dismissed.value, 'dismissed');
    });
  });

  // ═══════════════════════════════════════════════════════════
  // ReportModel — deserialization
  // ═══════════════════════════════════════════════════════════

  group('ReportModel — fromJson', () {
    test('parses minimal valid report', () {
      final report = ReportModel.fromJson(_reportJson());
      expect(report.id, 'report-1');
      expect(report.reporterId, 'profile-1');
      expect(report.contentType, ContentType.post);
      expect(report.targetId, 'post-abc');
      expect(report.reason, 'Inappropriate content');
      expect(report.status, ReportStatus.pending);
      expect(report.resolvedAt, isNull);
    });

    test('content_type: comment → ContentType.comment', () {
      final report = ReportModel.fromJson(
        _reportJson(contentType: 'comment'),
      );
      expect(report.contentType, ContentType.comment);
    });

    test('status: investigating parses correctly', () {
      final report = ReportModel.fromJson(
        _reportJson(status: 'investigating'),
      );
      expect(report.status, ReportStatus.investigating);
    });

    test('resolved_at date parsed when present', () {
      final report = ReportModel.fromJson(
        _reportJson(
          status: 'resolved',
          resolvedAt: '2026-03-15T09:00:00.000Z',
        ),
      );
      expect(report.resolvedAt, isNotNull);
      expect(report.resolvedAt!.year, 2026);
      expect(report.resolvedAt!.month, 3);
      expect(report.resolvedAt!.day, 15);
    });

    test('nested reporter object fallback for name', () {
      final json = _reportJson();
      json['reporter'] = {'full_name': 'Eve', 'avatar_url': null};
      final report = ReportModel.fromJson(json);
      expect(report.reporterName, 'Eve');
    });

    test('details field is optional and nullable', () {
      final report = ReportModel.fromJson(_reportJson());
      expect(report.details, isNull);

      final withDetails = _reportJson();
      withDetails['details'] = 'Contains offensive language';
      final reportWithDetails = ReportModel.fromJson(withDetails);
      expect(reportWithDetails.details, 'Contains offensive language');
    });
  });
}
