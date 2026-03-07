library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/post_model.dart';
import '../repositories/social_repository.dart';

class PostCard extends ConsumerWidget {
  const PostCard({required this.post, super.key});

  final PostModel post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final isPrivate = post.visibility == PostVisibility.membersOnly;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Stack(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.pushNamed(RouteNames.postDetail,
                pathParameters: {'id': post.id}),
            child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: club name + avatar + time
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.brandLight,
                    backgroundImage: post.clubLogoUrl != null
                        ? CachedNetworkImageProvider(post.clubLogoUrl!)
                        : null,
                    child: post.clubLogoUrl == null
                        ? Text(
                            (post.clubName?.isNotEmpty == true)
                                ? post.clubName![0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.brandDark),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.clubName ?? 'Club',
                            style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.bold)),
                        Text(
                          DateFormat('d MMM · h:mm a')
                              .format(post.createdAt.toLocal()),
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: AppColors.greyDark),
                        ),
                      ],
                    ),
                  ),
                  _PostTypeBadge(type: post.postType),
                ],
              ),

              const SizedBox(height: 12),

              // Caption
              Text(post.caption,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis),

              // Image
              if (post.imageUrl != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: post.imageUrl!,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Footer: likes + comments
              Row(
                children: [
                  Icon(Icons.favorite_border,
                      size: 18, color: AppColors.greyDark),
                  const SizedBox(width: 4),
                  Text('${post.likeCount}',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: AppColors.greyDark)),
                  const SizedBox(width: 16),
                  Icon(Icons.chat_bubble_outline,
                      size: 18, color: AppColors.greyDark),
                  const SizedBox(width: 4),
                  Text('${post.commentCount}',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: AppColors.greyDark)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => SocialRepository.instance.likePost(post.id),
                    child: const Icon(Icons.thumb_up_outlined,
                        size: 20, color: AppColors.greyDark),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
          // Private indicator dot — top-left corner
          if (isPrivate)
            Positioned(
              top: 10,
              left: 10,
              child: Tooltip(
                message: 'Members only',
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.greyDark,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PostTypeBadge extends StatelessWidget {
  const _PostTypeBadge({required this.type});

  final PostType type;

  Color get _color => switch (type) {
        PostType.announcement => AppColors.info,
        PostType.update => AppColors.brand,
        PostType.gallery => AppColors.award,
        PostType.poll => AppColors.greyDark,
      };

  String get _label => switch (type) {
        PostType.announcement => 'Announcement',
        PostType.update => 'Update',
        PostType.gallery => 'Gallery',
        PostType.poll => 'Poll',
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _label,
        style: TextStyle(
          fontSize: 10,
          color: _color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
