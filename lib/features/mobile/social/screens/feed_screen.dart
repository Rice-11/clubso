library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../club/providers/club_providers.dart';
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
  String _universityId = '';
  // Cache key to detect when membership list changes and re-trigger the feed.
  String _memberClubIdsKey = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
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

    // Trigger (re)load when universityId becomes available or memberships change.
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

    // Cap at 3 for tab display (spec: max 3 clubs per student).
    final tabMemberships = activeMemberships.take(3).toList();

    final bellButton = IconButton(
      icon: Badge(
        label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
        isLabelVisible: unreadCount > 0,
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => context.pushNamed(RouteNames.notifications),
    );

    // No joined clubs — simple single-tab view
    if (tabMemberships.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('CLUBSO'),
          centerTitle: true,
          actions: [bellButton],
        ),
        body: _AllFeedBody(
          universityId: _universityId,
          memberClubIds: memberClubIds,
          state: state,
          scrollController: _scrollController,
        ),
      );
    }

    // With joined clubs — show filter tabs
    return DefaultTabController(
      key: ValueKey(tabMemberships.length),
      length: tabMemberships.length + 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('CLUBSO'),
          centerTitle: true,
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              const Tab(text: 'All'),
              ...tabMemberships.map((m) => Tab(text: m.clubName ?? 'Club')),
            ],
          ),
          actions: [bellButton],
        ),
        body: TabBarView(
          children: [
            _AllFeedBody(
              universityId: _universityId,
              memberClubIds: memberClubIds,
              state: state,
              scrollController: _scrollController,
            ),
            // Per-club tabs: user IS a member, so include private posts.
            ...tabMemberships.map(
              (m) => _ClubFeedTab(
                clubId: m.clubId,
                isMember: true,
                isManager: m.role.canManageClub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// All-feed tab body (existing logic)
// ─────────────────────────────────────────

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
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: AppColors.greyDark),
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

// ─────────────────────────────────────────
// Per-club feed tab
// ─────────────────────────────────────────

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
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: AppColors.greyDark),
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
