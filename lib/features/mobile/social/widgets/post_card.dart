library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/post_model.dart';
import '../models/report_model.dart';
import '../repositories/social_repository.dart';
import 'comment_sheet.dart';
import 'pin_confirmation_sheet.dart';
import 'poll_vote_section.dart';
import 'report_sheet.dart';

class PostCard extends ConsumerStatefulWidget {
  const PostCard({
    required this.post,
    this.canPin = false,
    this.onPinToggle,
    super.key,
  });

  final PostModel post;

  /// If true, a pin/unpin option appears in the card menu.
  /// Should only be passed when the viewer has a leadership/management role.
  final bool canPin;

  /// Called with the desired [pin] state once the action is confirmed.
  final Future<void> Function(bool pin)? onPinToggle;

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  bool _liked = false;
  bool _initiallyLiked = false;

  String _formatCount(int n) {
    if (n < 1000) return '$n';
    if (n < 10000) {
      final d = (n / 1000);
      final rounded = (d * 10).round() / 10;
      return rounded == rounded.truncateToDouble()
          ? '${rounded.toInt()}k'
          : '${rounded.toStringAsFixed(1)}k';
    }
    return '${(n / 1000).truncate()}k';
  }

  String get _profileId => ref.read(profileProvider).profile?.profileId ?? '';

  String get _prefsKey => 'liked_posts_$_profileId';

  @override
  void initState() {
    super.initState();
    _loadLikeState();
  }

  bool _imagesPrecached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imagesPrecached) {
      if (widget.post.imageUrl != null) {
        precacheImage(
          CachedNetworkImageProvider(widget.post.imageUrl!),
          context,
        );
      }
      for (final url in widget.post.galleryUrls) {
        precacheImage(CachedNetworkImageProvider(url), context);
      }
      _imagesPrecached = true;
    }
  }

  Future<void> _loadLikeState() async {
    // Capture ref-dependent values before the async gap — ref is unsafe
    // to access after the widget may have been unmounted.
    final prefsKey = _prefsKey;
    final prefs = await SharedPreferences.getInstance();
    final liked = prefs.getStringList(prefsKey) ?? [];
    if (mounted) {
      setState(() {
        _liked = liked.contains(widget.post.id);
        _initiallyLiked = _liked;
      });
    }
  }

  Future<void> _toggleLike() async {
    final newLiked = !_liked;
    setState(() => _liked = newLiked);

    final prefsKey = _prefsKey; // capture before async gap
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(prefsKey) ?? [];
    if (newLiked) {
      if (!list.contains(widget.post.id)) list.add(widget.post.id);
      SocialRepository.instance.likePost(widget.post.id);
    } else {
      list.remove(widget.post.id);
      SocialRepository.instance.unlikePost(widget.post.id);
    }
    await prefs.setStringList(prefsKey, list);
  }

  /// Delta from the DB count based on local toggle state.
  int get _likeDelta => (_liked ? 1 : 0) - (_initiallyLiked ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final post = widget.post;
    final isAnnouncement = post.isUniversityAnnouncement;
    final isPrivate = post.visibility == PostVisibility.membersOnly;
    final profileId = ref.watch(profileProvider).profile?.profileId ?? '';

    final cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── University announcement accent banner ─────────────────
        if (isAnnouncement)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            color: AppColors.info.withValues(alpha: 0.08),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 13,
                  color: AppColors.info,
                ),
                const SizedBox(width: 6),
                Text(
                  'OFFICIAL · University Administration',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.info,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ───────────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar — shield icon for university announcements
                  if (isAnnouncement)
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        color: AppColors.info,
                        size: 20,
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: post.clubId != null
                          ? () => context.pushNamed(
                              RouteNames.clubDetail,
                              pathParameters: {'id': post.clubId!},
                            )
                          : null,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 20,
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
                                      color: AppColors.brandDark,
                                    ),
                                  )
                                : null,
                          ),
                          if (isPrivate)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: AppColors.greyDark,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context).colorScheme.surface,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (post.isPinned && !isAnnouncement) ...[
                              const Icon(
                                Icons.push_pin,
                                size: 12,
                                color: AppColors.brand,
                              ),
                              const SizedBox(width: 3),
                            ],
                            Flexible(
                              child: Text(
                                isAnnouncement
                                    ? 'University Administration'
                                    : (post.clubName ?? 'Club'),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isAnnouncement ? AppColors.info : null,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          isAnnouncement
                              ? 'ANNOUNCEMENT'
                              : _postTypeLabel(post.postType),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isAnnouncement
                                ? AppColors.info.withValues(alpha: 0.8)
                                : AppColors.greyDark,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // No three-dot menu for official announcements
                  if (!isAnnouncement)
                    _PostMenuButton(
                      post: post,
                      profileId: profileId,
                      canPin: widget.canPin,
                      onPinToggle: widget.onPinToggle,
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Media (shown before caption per design) ──────────
              if (widget.post.postType == PostType.gallery &&
                  widget.post.galleryUrls.isNotEmpty) ...[
                _GalleryCarousel(
                  urls: widget.post.galleryUrls,
                  aspectRatio: widget.post.aspectRatio,
                ),
                const SizedBox(height: 10),
              ] else if (widget.post.imageUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: widget.post.aspectRatio != null
                      ? AspectRatio(
                          aspectRatio: widget.post.aspectRatio!.ratio,
                          child: CachedNetworkImage(
                            imageUrl: widget.post.imageUrl!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: widget.post.imageUrl!,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
                const SizedBox(height: 10),
              ],

              // ── Caption ──────────────────────────────────────────
              Text(
                widget.post.caption,
                style: theme.textTheme.bodyMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),

              // ── Linked event tile (update posts) ─────────────────
              if (widget.post.postType == PostType.update &&
                  widget.post.eventId != null) ...[
                const SizedBox(height: 10),
                _LinkedEventTile(post: widget.post),
              ],

              // ── Poll options ─────────────────────────────────────
              if (widget.post.postType == PostType.poll &&
                  widget.post.pollOptions.isNotEmpty) ...[
                const SizedBox(height: 10),
                PollVoteSection(post: widget.post),
              ],

              const SizedBox(height: 12),

              // ── Footer ───────────────────────────────────────────
              Row(
                children: [
                  // Like button
                  GestureDetector(
                    onTap: _toggleLike,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        _liked ? Icons.favorite : Icons.favorite_border,
                        key: ValueKey(_liked),
                        size: 22,
                        color: _liked
                            ? const Color(0xFFE0628E)
                            : AppColors.greyDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatCount(widget.post.likeCount + _likeDelta),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Comment button
                  GestureDetector(
                    onTap: () => CommentSheet.show(context, widget.post),
                    child: const Icon(
                      Icons.chat_bubble_outline,
                      size: 22,
                      color: AppColors.greyDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => CommentSheet.show(context, widget.post),
                    child: Text(
                      '${widget.post.commentCount}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
      ],
    );

    // Every card gets an explicit surface background so it renders correctly in
    // both light and dark mode regardless of what the parent scaffold provides.
    if (!isAnnouncement) {
      return ColoredBox(color: theme.colorScheme.surface, child: cardContent);
    }

    // University announcements get a blue left accent border on surface.
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.info, width: 3.5)),
          color: AppColors.info.withValues(alpha: 0.03),
        ),
        child: cardContent,
      ),
    );
  }

  String _postTypeLabel(PostType type) => switch (type) {
    PostType.announcement => 'ANNOUNCEMENT',
    PostType.update => 'UPDATE',
    PostType.gallery => 'PHOTO GALLERY',
    PostType.poll => 'VOTE POLL',
  };
}

// ─── Gallery carousel with dot indicator ──────────────────────────────────────

class _GalleryCarousel extends StatefulWidget {
  const _GalleryCarousel({required this.urls, this.aspectRatio});

  final List<String> urls;

  /// When set, the carousel height is driven by this ratio instead of the
  /// fixed 200 px default. Null preserves backwards-compatible behaviour.
  final PostAspectRatio? aspectRatio;

  @override
  State<_GalleryCarousel> createState() => _GalleryCarouselState();
}

class _GalleryCarouselState extends State<_GalleryCarousel> {
  int _page = 0;
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pageView = PageView.builder(
      controller: _controller,
      itemCount: widget.urls.length,
      onPageChanged: (i) => setState(() => _page = i),
      itemBuilder: (_, i) => CachedNetworkImage(
        imageUrl: widget.urls[i],
        fit: BoxFit.cover,
        width: double.infinity,
      ),
    );

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: widget.aspectRatio != null
              ? AspectRatio(
                  aspectRatio: widget.aspectRatio!.ratio,
                  child: pageView,
                )
              : SizedBox(height: 200, child: pageView),
        ),
        if (widget.urls.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.urls.length, (i) {
              final active = i == _page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? AppColors.brand : AppColors.grey,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

// ─── Linked event tile ────────────────────────────────────────────────────────

class _LinkedEventTile extends StatelessWidget {
  const _LinkedEventTile({required this.post});

  final PostModel post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = post.linkedEventTitle ?? 'View Event';
    final effectiveStart = post.linkedEventEffectiveStartTime;
    final dateLabel = effectiveStart != null
        ? effectiveStart.toLocal().toString().substring(0, 16)
        : null;

    return GestureDetector(
      onTap: () => context.pushNamed(
        RouteNames.eventDetail,
        pathParameters: {'id': post.eventId!},
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.brand.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.brand.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.brand.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.event_rounded,
                size: 20,
                color: AppColors.brandDark,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (dateLabel != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      dateLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.brandDark,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Three-dot menu button ────────────────────────────────────────────────────

class _PostMenuButton extends StatefulWidget {
  const _PostMenuButton({
    required this.post,
    required this.profileId,
    required this.canPin,
    required this.onPinToggle,
  });

  final PostModel post;
  final String profileId;
  final bool canPin;
  final Future<void> Function(bool pin)? onPinToggle;

  @override
  State<_PostMenuButton> createState() => _PostMenuButtonState();
}

class _PostMenuButtonState extends State<_PostMenuButton> {
  bool _loading = false;

  Future<void> _handlePin() async {
    if (widget.onPinToggle == null) return;

    if (widget.post.isPinned) {
      setState(() => _loading = true);
      try {
        await widget.onPinToggle!(false);
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    } else {
      await PinConfirmationSheet.show(
        context,
        clubId: widget.post.clubId ?? '',
        onConfirmPin: () => widget.onPinToggle!(true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return GestureDetector(
      onTap: () => _showMenu(context),
      behavior: HitTestBehavior.opaque,
      child: const Padding(
        padding: EdgeInsets.only(left: 8),
        child: Icon(Icons.more_horiz, color: AppColors.greyDark, size: 22),
      ),
    );
  }

  void _showMenu(BuildContext outerContext) {
    showModalBottomSheet<void>(
      context: outerContext,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
              if (widget.canPin)
                ListTile(
                  leading: Icon(
                    widget.post.isPinned
                        ? Icons.push_pin
                        : Icons.push_pin_outlined,
                    color: AppColors.brand,
                  ),
                  title: Text(widget.post.isPinned ? 'Unpin post' : 'Pin post'),
                  onTap: () {
                    Navigator.pop(outerContext);
                    _handlePin();
                  },
                ),
              ListTile(
                leading: const Icon(
                  Icons.flag_outlined,
                  color: AppColors.danger,
                ),
                title: const Text('Report post'),
                onTap: () {
                  Navigator.pop(outerContext);
                  ReportSheet.show(
                    outerContext,
                    reporterId: widget.profileId,
                    contentType: ContentType.post,
                    targetId: widget.post.id,
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}
