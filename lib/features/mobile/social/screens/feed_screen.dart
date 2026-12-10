library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../club/providers/club_providers.dart';
import '../../home/screens/leader_quick_actions_page.dart';
import '../../notification/providers/notification_providers.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/social_providers.dart';
import '../repositories/social_repository.dart';
import '../widgets/post_card.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _scrollController = ScrollController();

  // Created after memberships load so leaders start on Main Feed instead of flashing Quick Actions.
  PageController? _pageController;

  int _currentPageIndex = 0;
  int _prevPageIndex = 0;

  // Pause horizontal swiping briefly after a page change so vertical scrolling isn't blocked.
  bool _isPageSettling = false;
  Timer? _settleTimer;

  // Blocks horizontal page swipes in the same touch event when a vertical wheel starts scrolling.
  final _PageLock _pageLock = _PageLock();
  Timer? _pageSnapTimer;

  String _universityId = '';
  String _memberClubIdsKey = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _pageSnapTimer?.cancel();
    _settleTimer?.cancel();
    _pageController?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    _settleTimer?.cancel();
    setState(() {
      _prevPageIndex = _currentPageIndex;
      _currentPageIndex = index;
      _isPageSettling = true;
    });
    // Give the page snap animation ~300 ms to finish settling on slower phones.
    _settleTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _isPageSettling = false);
      _settleTimer = null;
    });
  }

  void _onScroll() {
    if (_universityId.isEmpty) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(feedProvider.notifier).loadMore(_universityId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(feedProvider);

    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final profile = ref.watch(profileProvider).profile;
    final profileId = profile?.profileId ?? '';
    final universityId = profile?.universityId ?? '';

    final membershipsAsync = profileId.isNotEmpty
        ? ref.watch(myActiveMembershipsProvider(profileId))
        : null;
    final activeMemberships = membershipsAsync?.asData?.value ?? [];
    final memberClubIds = activeMemberships.map((m) => m.clubId).toList();
    final idsKey = memberClubIds.join(',');

    if (universityId.isNotEmpty &&
        (_universityId != universityId || _memberClubIdsKey != idsKey)) {
      _universityId = universityId;
      _memberClubIdsKey = idsKey;
      // Skip loading if posts were already preloaded during login so no spinner flashes.
      if (state.posts.isEmpty && !state.isLoading) {
        Future.microtask(
          () => ref
              .read(feedProvider.notifier)
              .load(universityId, memberClubIds: memberClubIds),
        );
      }
    }

    final leaderClub = activeMemberships
        .where((m) => m.role.canManageClub)
        .firstOrNull;

    // Leaders have an extra Quick Actions page at index 0, shifting Main Feed to index 1.
    final hasQuickActionsPage = leaderClub != null;
    final leaderOffset = hasQuickActionsPage ? 1 : 0;

    if (_pageController == null && activeMemberships.isNotEmpty) {
      _currentPageIndex = leaderOffset;
      _prevPageIndex = leaderOffset;
      _pageController = PageController(initialPage: leaderOffset);
    }

    final totalPages = activeMemberships.length + 1 + leaderOffset;
    if (_currentPageIndex >= totalPages) {
      _currentPageIndex = (totalPages - 1).clamp(0, totalPages - 1);
    }

    final feedLabels = [
      if (hasQuickActionsPage) 'Quick Actions',
      'Main Feed',
      ...activeMemberships.map((m) => m.clubName ?? 'Club'),
    ];

    final bellButton = IconButton(
      icon: Badge(
        label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
        isLabelVisible: unreadCount > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => context.pushNamed(RouteNames.notifications),
    );

    final statusBarHeight = MediaQuery.of(context).padding.top;

    final glassHeader = _GlassHeaderPill(
      title: _buildTitle(
        feedLabels,
        hasQuickActionsPage: hasQuickActionsPage,
        leaderOffset: leaderOffset,
      ),
      action: bellButton,
    );

    final body = (_pageController == null || activeMemberships.isEmpty)
        ? _AllFeedBody(
            universityId: _universityId,
            memberClubIds: memberClubIds,
            state: state,
            scrollController: _scrollController,
          )
        : PageView(
            controller: _pageController!,
            allowImplicitScrolling: true,
            // Disable horizontal swipes while the page settles so upward scrolls don't get stuck.
            physics: _isPageSettling
                ? const NeverScrollableScrollPhysics()
                : _StrongSwipePagePhysics(lock: _pageLock),
            onPageChanged: _onPageChanged,
            children: [
              if (hasQuickActionsPage)
                LeaderQuickActionsPage(
                  clubId: leaderClub.clubId,
                  onVerticalScrollStart: () {
                    _pageLock.locked = true;
                    // Snap back any slight sideways drift after scrolling vertically for 300 ms.
                    _pageSnapTimer ??= Timer(
                      const Duration(milliseconds: 300),
                      () {
                        if (mounted) {
                          _pageController?.jumpToPage(_currentPageIndex);
                        }
                        _pageSnapTimer = null;
                      },
                    );
                  },
                  onVerticalScrollEnd: () {
                    _pageLock.locked = false;
                    _pageSnapTimer?.cancel();
                    _pageSnapTimer = null;
                  },
                ),

              _AllFeedBody(
                universityId: _universityId,
                memberClubIds: memberClubIds,
                state: state,
                scrollController: _scrollController,
              ),

              ...activeMemberships.map(
                (m) => _ClubFeedTab(
                  clubId: m.clubId,
                  isMember: true,
                  isManager: m.role.canManageClub,
                ),
              ),
            ],
          );

    // Fade the background color over the status bar so system icons stay readable over scrolled images.
    final scrimColor = theme.colorScheme.surfaceContainerLow;
    final statusBarScrim = IgnorePointer(
      child: Container(
        height: statusBarHeight + _kHeaderTopGap,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scrimColor, scrimColor.withValues(alpha: 0)],
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLow,
      body: Stack(
        fit: StackFit.expand,
        children: [
          body,
          Positioned(
            top: statusBarHeight + _kHeaderTopGap,
            left: _kHeaderPillMargin,
            right: _kHeaderPillMargin,
            child: glassHeader,
          ),
          // Fades to clear right where the top pill starts so it doesn't dim the pill.
          Positioned(top: 0, left: 0, right: 0, child: statusBarScrim),
        ],
      ),
    );
  }

  Widget _buildTitle(
    List<String> labels, {
    required bool hasQuickActionsPage,
    required int leaderOffset,
  }) {
    final safeIndex = _currentPageIndex.clamp(0, labels.length - 1);
    final hasMultiple = labels.length > 1;
    final goingForward = _currentPageIndex >= _prevPageIndex;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: hasMultiple
          ? () => _showFeedPicker(
              labels,
              hasQuickActionsPage: hasQuickActionsPage,
              leaderOffset: leaderOffset,
            )
          : null,
      child: _AnimatedFeedLabel(
        label: labels[safeIndex],
        goingForward: goingForward,
      ),
    );
  }

  void _showFeedPicker(
    List<String> labels, {
    required bool hasQuickActionsPage,
    required int leaderOffset,
  }) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.grey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 4),
          ...labels.asMap().entries.map(
            (e) => ListTile(
              leading: Icon(
                _pickerIcon(
                  index: e.key,
                  hasQuickActionsPage: hasQuickActionsPage,
                  leaderOffset: leaderOffset,
                ),
              ),
              title: Text(e.value),
              selected: e.key == _currentPageIndex,
              selectedColor: AppColors.brand,
              onTap: () {
                Navigator.pop(ctx);
                _pageController?.animateToPage(
                  e.key,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                );
              },
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }

  IconData _pickerIcon({
    required int index,
    required bool hasQuickActionsPage,
    required int leaderOffset,
  }) {
    if (hasQuickActionsPage && index == 0)
      return Icons.manage_accounts_outlined;
    if (index == leaderOffset) return Icons.dynamic_feed_outlined;
    return Icons.groups_outlined;
  }
}

class _AnimatedFeedLabel extends StatefulWidget {
  const _AnimatedFeedLabel({required this.label, required this.goingForward});

  final String label;
  final bool goingForward;

  @override
  State<_AnimatedFeedLabel> createState() => _AnimatedFeedLabelState();
}

class _AnimatedFeedLabelState extends State<_AnimatedFeedLabel>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late String _from;
  late String _to;
  late bool _goingForward;

  @override
  void initState() {
    super.initState();
    _from = widget.label;
    _to = widget.label;
    _goingForward = widget.goingForward;
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 260),
      vsync: this,
    )..value = 1.0;
  }

  @override
  void didUpdateWidget(_AnimatedFeedLabel old) {
    super.didUpdateWidget(old);
    if (old.label != widget.label) {
      _from = old.label;
      _to = widget.label;
      _goingForward = widget.goingForward;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_ctrl.value);
        final dir = _goingForward ? 1.0 : -1.0;
        final animating = t < 1.0;

        return ClipRect(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              return SizedBox(
                width: w,
                // Let ClipRect above handle horizontal clipping so text height isn't clipped.
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    if (animating)
                      Transform.translate(
                        offset: Offset(-w * dir * t, 0),
                        child: Text(_from, style: style, maxLines: 1),
                      ),
                    Transform.translate(
                      offset: animating
                          ? Offset(w * dir * (1 - t), 0)
                          : Offset.zero,
                      child: Text(_to, style: style, maxLines: 1),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

const _kHeaderPillHeight = 52.0;
const _kHeaderPillMargin = 28.0;
const _kHeaderTopGap = 10.0;

double _headerContentInset(BuildContext context) {
  return MediaQuery.of(context).padding.top +
      _kHeaderTopGap +
      _kHeaderPillHeight +
      _kHeaderTopGap;
}

class _GlassHeaderPill extends StatelessWidget {
  const _GlassHeaderPill({required this.title, required this.action});

  final Widget title;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final barColor = cs.surface.withValues(alpha: 0.72);
    final borderColor = cs.onSurface.withValues(alpha: 0.12);

    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: _kHeaderPillHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: borderColor, width: 0.8),
          ),
          // Match the 48px bell slot on the left so the title stays centered.
          child: Row(
            children: [
              const SizedBox(width: 48),
              Expanded(child: Center(child: title)),
              SizedBox(width: 48, child: Center(child: action)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllFeedBody extends ConsumerWidget {
  const _AllFeedBody({
    required this.universityId,
    required this.memberClubIds,
    required this.state,
    required this.scrollController,
  });

  final String universityId;
  final List<String> memberClubIds;
  final FeedState state;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topPad = _headerContentInset(context);
    return RefreshIndicator(
      color: AppColors.brand,
      displacement: topPad + 16,
      onRefresh: () => ref
          .read(feedProvider.notifier)
          .load(universityId, memberClubIds: memberClubIds),
      child: state.isLoading
          ? CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.only(top: topPad),
                  sliver: const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
              ],
            )
          : state.posts.isEmpty
          ? CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.only(top: topPad),
                  sliver: SliverFillRemaining(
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
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(color: AppColors.greyDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            )
          : ListView.builder(
              controller: scrollController,
              cacheExtent: 3000.0,
              padding: EdgeInsets.only(top: topPad, bottom: 120),
              itemCount: state.posts.length + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == state.posts.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return PostCard(post: state.posts[index]);
              },
            ),
    );
  }
}

class _PageLock {
  bool locked = false;
}

/// Only flips pages on a fast swipe so slight sideways finger drift during vertical scrolling springs back.
class _StrongSwipePagePhysics extends PageScrollPhysics {
  const _StrongSwipePagePhysics({
    super.parent = const ClampingScrollPhysics(),
    this.lock,
  });

  final _PageLock? lock;

  @override
  _StrongSwipePagePhysics applyTo(ScrollPhysics? ancestor) =>
      _StrongSwipePagePhysics(parent: buildParent(ancestor), lock: lock);

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (lock?.locked == true) return 0.0;
    return super.applyPhysicsToUserOffset(position, offset);
  }

  static const double _minFlingVelocity = 700.0;

  // Smooth snap spring that settles quickly without bouncing.
  static const SpringDescription _snapSpring = SpringDescription(
    mass: 0.5,
    stiffness: 500,
    damping: 32,
  );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final Tolerance tol = toleranceFor(position);
    final double pageSize = position.viewportDimension;
    double page = position.pixels / pageSize;

    if (velocity < -_minFlingVelocity) {
      page -= 0.5;
    } else if (velocity > _minFlingVelocity) {
      page += 0.5;
    }

    final double target = page.roundToDouble() * pageSize;
    if ((target - position.pixels).abs() < tol.distance) return null;

    return ScrollSpringSimulation(
      _snapSpring,
      position.pixels,
      target,
      velocity,
      tolerance: tol,
    );
  }
}

class _ClubFeedTab extends ConsumerWidget {
  const _ClubFeedTab({
    required this.clubId,
    required this.isMember,
    this.isManager = false,
  });

  final String clubId;
  final bool isMember;
  final bool isManager;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topPad = _headerContentInset(context);
    final postsAsync = ref.watch(clubFeedProvider((clubId, isMember)));

    return postsAsync.when(
      loading: () => CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: topPad),
            sliver: const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        ],
      ),
      error: (e, _) => CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: topPad),
            sliver: SliverFillRemaining(
              child: Center(
                child: Text(
                  'Failed to load posts',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: AppColors.greyDark),
                ),
              ),
            ),
          ),
        ],
      ),
      data: (posts) => RefreshIndicator(
        color: AppColors.brand,
        displacement: topPad + 16,
        onRefresh: () =>
            ref.refresh(clubFeedProvider((clubId, isMember)).future),
        child: posts.isEmpty
            ? CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.only(top: topPad),
                    sliver: SliverFillRemaining(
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
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: AppColors.greyDark),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                cacheExtent: 3000.0,
                padding: EdgeInsets.only(top: topPad, bottom: 120),
                itemCount: posts.length,
                itemBuilder: (context, index) => PostCard(
                  post: posts[index],
                  canPin: isManager,
                  onPinToggle: isManager
                      ? (pin) async {
                          await SocialRepository.instance.togglePinPost(
                            postId: posts[index].id,
                            pin: pin,
                          );
                          ref.invalidate(clubFeedProvider((clubId, isMember)));
                        }
                      : null,
                ),
              ),
      ),
    );
  }
}
