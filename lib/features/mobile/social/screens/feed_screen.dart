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

  // Initialised lazily in the first build that has membership data, so we can
  // set the correct initialPage (Main Feed, not Quick Actions for leaders)
  // without a visible flash.
  PageController? _pageController;

  int _currentPageIndex = 0;
  int _prevPageIndex = 0;

  // True for ~300 ms after a page change while the spring animation settles.
  // During this window the PageView is switched to NeverScrollableScrollPhysics
  // so its HorizontalDragGestureRecognizer never enters the gesture arena,
  // allowing child ListViews to win the arena for vertical input unopposed.
  bool _isPageSettling = false;
  Timer? _settleTimer;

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
    // The spring (mass=0.5, stiffness=500, damping=32) settles in ~160 ms.
    // 300 ms gives margin for frame-timing variance across devices.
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
      // Skip the initial fetch if the feed was already pre-warmed by the login
      // transition (posts exist and nothing is currently loading). This prevents
      // a spinner appearing during the radial reveal animation.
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
            // During the post-swipe spring settling window (~300 ms) use
            // NeverScrollableScrollPhysics so the PageView's internal Scrollable
            // does not register a HorizontalDragGestureRecognizer. This prevents
            // the recognizer from winning the gesture arena against a child
            // ListView's VerticalDragGestureRecognizer — fixing the "hover" bug
            // where upward swipes were misread as horizontal during settling.
            // Outside the settling window, _StrongSwipePagePhysics enforces the
            // high-velocity threshold and spring-back behaviour as before.
            physics: _isPageSettling
                ? const NeverScrollableScrollPhysics()
                : _StrongSwipePagePhysics(lock: _pageLock),
            onPageChanged: _onPageChanged,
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
          );

    // Gradient scrim that fades the feed background colour over the status
    // bar area so system indicators (time, battery, wifi) stay legible even
    // when a post image scrolls directly behind them.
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

    // surfaceContainerLow is Material 3's recommended "page background behind
    // cards" colour — it sits one tone below the card surface, creating the
    // subtle depth that modern social feeds rely on.  In light mode this
    // resolves to a very light off-white; in dark mode to a slightly-elevated
    // dark surface.  Falling back to scaffoldBackgroundColor keeps the design
    // correct even if the colour scheme doesn't provide the tonal surface.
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
          // Scrim sits above pill in z-order but fades to transparent exactly
          // where the pill begins, so the pill is unaffected visually.
          Positioned(top: 0, left: 0, right: 0, child: statusBarScrim),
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

// ── Push-slide title animation ────────────────────────────────────────────
//
// Old label slides out in the swipe direction; new label slides in from the
// opposite side — both move together on a single invisible rail so they
// never overlap. No arrow shown; tap still opens the feed picker.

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
    )..value = 1.0; // start in completed state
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
                // Let text drive the height naturally; Stack is non-clipping
                // here because ClipRect above handles the horizontal bounds.
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // Outgoing: slides from center → off-screen in swipe dir
                    if (animating)
                      Transform.translate(
                        offset: Offset(-w * dir * t, 0),
                        child: Text(_from, style: style, maxLines: 1),
                      ),
                    // Incoming: slides from off-screen → center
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

// ── Glass header pill (mirrors _GlassNavPill) ─────────────────────────────
//
// Floats below the status bar with the same 28 px side margins as the nav
// pill, the same backdrop blur, and the same border — making top and bottom
// bars a matched pair.

const _kHeaderPillHeight = 52.0;
const _kHeaderPillMargin = 28.0; // horizontal margin — same as nav pill
const _kHeaderTopGap = 10.0; // gap between status-bar bottom and pill

/// Returns the total top inset that list content should use so the first
/// item rests just below the floating pill.
double _headerContentInset(BuildContext context) {
  return MediaQuery.of(context).padding.top +
      _kHeaderTopGap +
      _kHeaderPillHeight +
      _kHeaderTopGap;
}

class _GlassHeaderPill extends StatelessWidget {
  const _GlassHeaderPill({required this.title, required this.action});

  final Widget title;
  final Widget action; // bell button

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
          // Balanced Row: equal-width spacer on the left mirrors the action
          // button on the right so the title is always truly centred and the
          // LayoutBuilder inside _AnimatedFeedLabel gets a bounded max-width.
          child: Row(
            children: [
              const SizedBox(width: 48), // mirrors IconButton default width
              Expanded(child: Center(child: title)),
              SizedBox(width: 48, child: Center(child: action)),
            ],
          ),
        ),
      ),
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
