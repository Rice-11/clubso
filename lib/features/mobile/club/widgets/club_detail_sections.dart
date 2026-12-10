part of '../screens/club_detail_screen.dart';

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.club,
    required this.isManager,
    required this.uploadingBanner,
    required this.uploadingLogo,
    required this.onEditBanner,
    required this.onEditLogo,
  });

  final ClubModel club;
  final bool isManager;
  final bool uploadingBanner;
  final bool uploadingLogo;
  final VoidCallback onEditBanner;
  final VoidCallback onEditLogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topOffset = MediaQuery.paddingOf(context).top + kToolbarHeight;
    const avatarPad = 3.0;

    return Container(
      color: _kPageBg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: topOffset + 20),

            SizedBox(
              height: _kHeroImageHeight,
              child: Stack(
                children: [
                  GestureDetector(
                    onLongPress: isManager && !uploadingBanner
                        ? () {
                            HapticFeedback.mediumImpact();
                            onEditBanner();
                          }
                        : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: SizedBox.expand(
                        child: club.bannerUrl != null
                            ? CachedNetworkImage(
                                imageUrl: club.bannerUrl!,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF5E8E73),
                                      AppColors.brandDark,
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (isManager)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: GestureDetector(
                        onTap: uploadingBanner ? null : onEditBanner,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: uploadingBanner
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.camera_alt_outlined,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Edit',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(avatarPad),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _kPageBg,
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: _kAvatarRadius,
                        backgroundColor: AppColors.brandLight,
                        backgroundImage: club.logoUrl != null
                            ? CachedNetworkImageProvider(club.logoUrl!)
                            : null,
                        child: club.logoUrl == null
                            ? Text(
                                club.name[0],
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand,
                                ),
                              )
                            : null,
                      ),
                    ),
                    if (isManager)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: uploadingLogo ? null : onEditLogo,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: AppColors.brandDark,
                              shape: BoxShape.circle,
                              border: Border.all(color: _kPageBg, width: 2),
                            ),
                            child: uploadingLogo
                                ? const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        club.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                          letterSpacing: -0.5,
                          height: 1.15,
                        ),
                      ),
                      if (club.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          club.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
    this.titleColor,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey),
        boxShadow: const [
          BoxShadow(
            color: Color(0x07000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: titleColor ?? AppColors.black,
                  letterSpacing: -0.2,
                ),
              ),
              if (trailing != null) ...[const Spacer(), trailing!],
            ],
          ),
          child,
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.brandDark),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.black,
            letterSpacing: -0.3,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.brandDark),
            const SizedBox(height: 5),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditDescriptionSheet extends StatefulWidget {
  const _EditDescriptionSheet({required this.controller, required this.onSave});

  final TextEditingController controller;
  final Future<void> Function(String) onSave;

  @override
  State<_EditDescriptionSheet> createState() => _EditDescriptionSheetState();
}

class _EditDescriptionSheetState extends State<_EditDescriptionSheet> {
  bool _saving = false;

  Future<void> _save() async {
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(text);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      AppToast.showError(context, 'Failed to save: $e');
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Edit Description',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: widget.controller,
            maxLines: 5,
            minLines: 3,
            decoration: InputDecoration(
              hintText: 'Describe your club…',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 15,
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppFilledButton(
            onPressed: _saving ? null : _save,
            inline: true,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _ClubPostsTab extends ConsumerWidget {
  const _ClubPostsTab({
    required this.outerContext,
    required this.clubId,
    required this.isMember,
    required this.isManager,
    required this.clubStatus,
    required this.onScrollOffsetChanged,
    this.profileId,
  });

  final BuildContext outerContext;
  final String clubId;
  final bool isMember;
  final bool isManager;
  final ClubStatus clubStatus;
  final ValueChanged<double> onScrollOffsetChanged;
  final String? profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(clubFeedProvider((clubId, isMember)));
    final theme = Theme.of(context);
    final canCreatePosts = isManager && clubStatus == ClubStatus.active;

    final handle = NestedScrollView.sliverOverlapAbsorberHandleFor(
      outerContext,
    );
    Widget withScrollListener(Widget child) {
      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis != Axis.vertical) {
            return false;
          }
          onScrollOffsetChanged(notification.metrics.pixels);
          return false;
        },
        child: child,
      );
    }

    return postsAsync.when(
      loading: () => withScrollListener(
        CustomScrollView(
          slivers: [
            SliverOverlapInjector(handle: handle),
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            ),
          ],
        ),
      ),
      error: (e, _) => withScrollListener(
        CustomScrollView(
          slivers: [
            SliverOverlapInjector(handle: handle),
            SliverFillRemaining(
              child: Center(
                child: Text(
                  'Failed to load posts',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      data: (posts) => withScrollListener(
        RefreshIndicator(
          color: AppColors.brand,
          onRefresh: () =>
              ref.refresh(clubFeedProvider((clubId, isMember)).future),
          child: CustomScrollView(
            cacheExtent: 3000.0,
            slivers: [
              SliverOverlapInjector(handle: handle),
              if (canCreatePosts)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => context.pushNamed(
                          RouteNames.createPost,
                          queryParameters: {'clubId': clubId},
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.brand,
                          side: const BorderSide(color: AppColors.brand),
                          textStyle: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('New Post'),
                      ),
                    ),
                  ),
                ),
              if (isManager && clubStatus != ClubStatus.active)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        'Posting is unavailable while this club is ${clubStatus.value}.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              if (posts.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.article_outlined,
                          size: 64,
                          color: AppColors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No posts yet',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => PostCard(
                      post: posts[index],
                      canPin: canCreatePosts,
                      onPinToggle: canCreatePosts
                          ? (pin) async {
                              await SocialRepository.instance.togglePinPost(
                                postId: posts[index].id,
                                pin: pin,
                              );
                              ref.invalidate(
                                clubFeedProvider((clubId, isMember)),
                              );
                            }
                          : null,
                    ),
                    childCount: posts.length,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
