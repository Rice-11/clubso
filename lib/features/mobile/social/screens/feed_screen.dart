library;

import 'dart:async';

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

  // Initialised lazily in the first build that has membership data, so we can
  // set the correct initialPage (Main Feed, not Quick Actions for leaders)
  // without a visible flash.
  PageController? _pageController;

  int _currentPageIndex = 0;
  int _prevPageIndex = 0;

  // Shared mutable lock read by _StrongSwipePagePhysics.applyPhysicsToUserOffset.
  // Setting locked = true in the Listener phase (phase 1) means the PageView's
  // drag recognizer (phase 2) sees locked = true in the SAME pointer event and
  // returns 0 offset — no frame delay, no race condition.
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
    _pageController?.dispose();
    _scrollController.dispose();
    super.dispose();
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
      Future.microtask(
        () => ref
            .read(feedProvider.notifier)
            .load(universityId, memberClubIds: memberClubIds),
      );
    }

    final leaderClub =
        activeMemberships.where((m) => m.role.canManageClub).firstOrNull;

    // Leaders get a Quick Actions page inserted at index 0, so Main Feed
    // shifts to index 1. This offset is used throughout.
    final hasQuickActionsPage = leaderClub != null;
    final leaderOffset = hasQuickActionsPage ? 1 : 0;

    // Lazily create the PageController once we know the correct starting page.
    // Using initialPage avoids any visible flash of the Quick Actions page.
    if (_pageController == null && activeMemberships.isNotEmpty) {
      _currentPageIndex = leaderOffset; // start at Main Feed
      _prevPageIndex = leaderOffset;
      _pageController = PageController(initialPage: leaderOffset);
    }

    // Clamp if the membership list shrank beneath the current page index.
    final totalPages = activeMemberships.length + 1 + leaderOffset;
    if (_currentPageIndex >= totalPages) {
      _currentPageIndex = (totalPages - 1).clamp(0, totalPages - 1);
    }

    // Labels match PageView children 1-to-1.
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

    return Scaffold(
      appBar: AppBar(
        title: _buildTitle(
          feedLabels,
          hasQuickActionsPage: hasQuickActionsPage,
          leaderOffset: leaderOffset,
        ),
        centerTitle: true,
        actions: [bellButton],
      ),
      body: (_pageController == null || activeMemberships.isEmpty)
          ? _AllFeedBody(
              universityId: _universityId,
              memberClubIds: memberClubIds,
              state: state,
              scrollController: _scrollController,
            )
          : PageView(
              controller: _pageController!,
              // Only commit to a page change when the horizontal fling is
              // deliberate (high velocity). Low-velocity horizontal drift
              // (e.g. an accidental component while scrolling the wheel)
              // springs back to the current page instead of navigating.
              physics: _StrongSwipePagePhysics(lock: _pageLock),
              onPageChanged: (index) => setState(() {
                _prevPageIndex = _currentPageIndex;
                _currentPageIndex = index;
              }),
              children: [
                // Quick Actions is the leftmost page for leaders.
                // Swiping left from here reaches Main Feed naturally.
                if (hasQuickActionsPage)
                  LeaderQuickActionsPage(
                    clubId: leaderClub.clubId,
                    onVerticalScrollStart: () {
                      // Lock fires in phase 1 (Listener). The drag recognizer
                      // runs in phase 2 and reads lock.locked — already true —
                      // so applyPhysicsToUserOffset returns 0. No frame delay.
                      _pageLock.locked = true;
                      // After ~300 ms of vertical scrolling, proactively snap
                      // back any displacement that built up before the lock.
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
            ),
    );
  }

  // ── Animated header title ─────────────────────────────────────────────────

  Widget _buildTitle(
    List<String> labels, {
    required bool hasQuickActionsPage,
    required int leaderOffset,
  }) {
    final safeIndex = _currentPageIndex.clamp(0, labels.length - 1);
    final hasMultiple = labels.length > 1;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: hasMultiple
          ? () => _showFeedPicker(
                labels,
                hasQuickActionsPage: hasQuickActionsPage,
                leaderOffset: leaderOffset,
              )
          : null,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: Alignment.center,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        transitionBuilder: (child, animation) {
          final goingForward = _currentPageIndex >= _prevPageIndex;
          final isIncoming = child.key == ValueKey(safeIndex);
          return ClipRect(
            child: SlideTransition(
              position: Tween<Offset>(
                begin: isIncoming
                    ? Offset(goingForward ? 1.0 : -1.0, 0)
                    : Offset(goingForward ? -1.0 : 1.0, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
        child: _FeedTitleContent(
          key: ValueKey(safeIndex),
          label: labels[safeIndex],
          showArrow: hasMultiple,
        ),
      ),
    );
  }

  /// Bottom sheet for jumping directly to any feed page.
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
              leading: Icon(_pickerIcon(
                index: e.key,
                hasQuickActionsPage: hasQuickActionsPage,
                leaderOffset: leaderOffset,
              )),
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
    if (hasQuickActionsPage && index == 0) return Icons.manage_accounts_outlined;
    if (index == leaderOffset) return Icons.dynamic_feed_outlined;
    return Icons.groups_outlined;
  }
}

// ── Title content widget ──────────────────────────────────────────────────

class _FeedTitleContent extends StatelessWidget {
  const _FeedTitleContent({
    super.key,
    required this.label,
    required this.showArrow,
  });

  final String label;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    if (!showArrow) return Text(label);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.arrow_downward_rounded, size: 16),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

// ── All-feed body ─────────────────────────────────────────────────────────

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
    return RefreshIndicator(
      color: AppColors.brand,
      onRefresh: () => ref
          .read(feedProvider.notifier)
          .load(universityId, memberClubIds: memberClubIds),
      child: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.posts.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.article_outlined, size: 64, color: AppColors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No posts yet',
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: AppColors.greyDark),
                  ),
                ],
              ),
            )
          : ListView.builder(
              controller: scrollController,
              padding: EdgeInsets.zero,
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

// ── Instagram-style page physics ──────────────────────────────────────────
//
// Only snaps to an adjacent page when the horizontal fling velocity exceeds
// [_minFlingVelocity]. Below that threshold the view springs back to the
// current page, so accidental horizontal drift while scrolling a child
// (e.g. the ListWheelScrollView on the Quick Actions page) never causes an
// unintended page change. Content still follows the finger during the drag,
// giving the natural "follow-and-spring-back" feel.

// Shared mutable state passed by reference into the physics object.
// Because it is mutated directly (no setState), the physics sees the updated
// value within the same pointer-event dispatch cycle.
class _PageLock {
  bool locked = false;
}

class _StrongSwipePagePhysics extends PageScrollPhysics {
  const _StrongSwipePagePhysics({
    super.parent = const ClampingScrollPhysics(),
    this.lock,
  });

  final _PageLock? lock;

  @override
  _StrongSwipePagePhysics applyTo(ScrollPhysics? ancestor) =>
      _StrongSwipePagePhysics(parent: buildParent(ancestor), lock: lock);

  // When the Quick Actions wheel is scrolling vertically, the Listener sets
  // lock.locked = true in phase 1. This method runs in phase 2 (the
  // HorizontalDragRecognizer's pointerRouter callback) and sees the already-
  // updated flag, returning 0 so the page cannot drift.
  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (lock?.locked == true) return 0.0;
    return super.applyPhysicsToUserOffset(position, offset);
  }

  static const double _minFlingVelocity = 700.0;

  // Critically-damped spring so any residual displacement on pointer-up
  // corrects in ~160 ms with zero overshoot.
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

// ── Per-club feed page ────────────────────────────────────────────────────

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
    final postsAsync = ref.watch(clubFeedProvider((clubId, isMember)));

    return postsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          'Failed to load posts',
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(color: AppColors.greyDark),
        ),
      ),
      data: (posts) => RefreshIndicator(
        color: AppColors.brand,
        onRefresh: () =>
            ref.refresh(clubFeedProvider((clubId, isMember)).future),
        child: posts.isEmpty
            ? Center(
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
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.greyDark,
                          ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: EdgeInsets.zero,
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
