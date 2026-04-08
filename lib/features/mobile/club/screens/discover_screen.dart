library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../edge/discovery_recommendation/discovery_recommendation_engine.dart';
import '../models/club_model.dart';
import '../models/club_membership_model.dart';
import '../providers/club_providers.dart';
import '../../event/models/event_model.dart';
import '../../event/models/event_registration_model.dart';
import '../../event/providers/providers.dart';
import '../../event/widgets/widgets.dart';
import '../../profile/providers/profile_provider.dart';

enum _DiscoverEventFilter { all, thisWeek, volunteer, workshops, sports }

extension _DiscoverEventFilterLabel on _DiscoverEventFilter {
  String get label => switch (this) {
    _DiscoverEventFilter.all => 'All Events',
    _DiscoverEventFilter.thisWeek => 'This Week',
    _DiscoverEventFilter.volunteer => 'Volunteer',
    _DiscoverEventFilter.workshops => 'Workshops',
    _DiscoverEventFilter.sports => 'Sports',
  };
}

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  _DiscoverEventFilter _selectedFilter = _DiscoverEventFilter.all;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  String _searchQuery = '';
  double _gradientOpacity = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    final opacity = (offset / 40.0).clamp(0.0, 1.0);
    if (opacity != _gradientOpacity) {
      setState(() => _gradientOpacity = opacity);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _load() {
    final profile = ref.read(profileProvider).profile;
    if (profile != null) {
      ref.read(discoverClubsProvider.notifier).load(profile.universityId);
      ref.read(discoverEventsProvider.notifier).load(profile.universityId);
    }
  }

  bool _matchesKeyword(EventModel event, String keyword) {
    final q = keyword.toLowerCase();
    return event.title.toLowerCase().contains(q) ||
        event.description.toLowerCase().contains(q) ||
        (event.categoryName?.toLowerCase().contains(q) ?? false) ||
        (event.clubName?.toLowerCase().contains(q) ?? false);
  }

  List<EventModel> _filteredEvents(List<EventModel> events, DateTime now) {
    final nowUtc = now.toUtc();
    final nowLocal = now.toLocal();
    var sorted = [
      ...events.where(
        (event) => event.effectiveEndTime.toUtc().isAfter(nowUtc),
      ),
    ]..sort((a, b) => a.startTime.compareTo(b.startTime));

    sorted = switch (_selectedFilter) {
      _DiscoverEventFilter.all => sorted,
      _DiscoverEventFilter.thisWeek => sorted.where((event) {
        final start = event.effectiveStartTime.toLocal();
        return start.isAfter(nowLocal.subtract(const Duration(hours: 1))) &&
            start.isBefore(nowLocal.add(const Duration(days: 7)));
      }).toList(),
      _DiscoverEventFilter.volunteer =>
        sorted
            .where((event) => event.eventType == EventType.volunteer)
            .toList(),
      _DiscoverEventFilter.workshops =>
        sorted.where((event) => _matchesKeyword(event, 'workshop')).toList(),
      _DiscoverEventFilter.sports =>
        sorted
            .where(
              (event) =>
                  _matchesKeyword(event, 'sport') ||
                  _matchesKeyword(event, 'football') ||
                  _matchesKeyword(event, 'badminton'),
            )
            .toList(),
    };

    if (_searchQuery.trim().isNotEmpty) {
      sorted = sorted.where((e) => _matchesKeyword(e, _searchQuery)).toList();
    }
    return sorted;
  }

  List<ClubModel> _filteredClubs(List<ClubModel> clubs) {
    if (_searchQuery.trim().isEmpty) return clubs;
    final q = _searchQuery.toLowerCase();
    return clubs
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.category.toLowerCase().contains(q),
        )
        .toList();
  }

  List<EventModel> _fromMyClubsEvents(
    List<EventModel> events,
    List<ClubMembershipModel> memberships,
  ) {
    final clubIds = memberships.map((m) => m.clubId).toSet();
    if (clubIds.isEmpty) return const [];
    return events
        .where(
          (event) => event.clubId != null && clubIds.contains(event.clubId),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final clubState = ref.watch(discoverClubsProvider);
    final eventState = ref.watch(discoverEventsProvider);
    final now = ref.watch(eventNowProvider);
    final theme = Theme.of(context);
    final profileInterests =
        profileState.profile?.interests ?? const <String>[];
    final normalizedInterests = [...profileInterests]
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final personalizationSeed = [
      profileState.profile?.profileId ?? 'anonymous',
      ...normalizedInterests.map(InterestCatalog.normalize),
    ].join('|');

    final activeMembershipsAsync = profileState.profile != null
        ? ref.watch(
            myActiveMembershipsProvider(profileState.profile!.profileId),
          )
        : const AsyncValue<List<ClubMembershipModel>>.data([]);
    final myRegistrationsAsync = profileState.profile != null
        ? ref.watch(myEventsProvider(profileState.profile!.profileId))
        : const AsyncValue<List<EventRegistrationModel>>.data([]);
    final activeMemberships = activeMembershipsAsync.maybeWhen(
      data: (memberships) => memberships,
      orElse: () => const <ClubMembershipModel>[],
    );
    final joinedClubIds = activeMemberships.map((m) => m.clubId).toSet();
    final registeredEventIds = myRegistrationsAsync.maybeWhen(
      data: (regs) => regs
          .where((reg) => reg.status.isActive)
          .map((reg) => reg.eventId)
          .toSet(),
      orElse: () => const <String>{},
    );

    final filteredEvents = _filteredEvents(eventState.events, now);
    final myClubEvents = _fromMyClubsEvents(filteredEvents, activeMemberships);
    final myClubEventIds = myClubEvents.map((e) => e.id).toSet();
    final excludedSuggestedEventIds = {
      ...myClubEventIds,
      ...registeredEventIds,
    };
    final clubCategoryById = {
      for (final club in clubState.clubs) club.id: club.category,
    };
    final suggestedEvents = DiscoveryRecommendationEngine.rankEvents(
      events: filteredEvents,
      interests: profileInterests,
      now: now,
      excludedEventIds: excludedSuggestedEventIds,
      clubCategoryById: clubCategoryById,
      personalizationSeed: personalizationSeed,
    ).take(4).toList();
    final exploreClubs = DiscoveryRecommendationEngine.rankClubs(
      clubs: _filteredClubs(clubState.clubs),
      interests: profileInterests,
      excludedClubIds: joinedClubIds,
      personalizationSeed: personalizationSeed,
    ).take(6).toList();

    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () async => _load(),
            color: AppColors.brand,
            child: CustomScrollView(
              controller: _scrollController,
              cacheExtent: 3000.0,
              slivers: [
                SliverAppBar(
                  title: const Text('Discover'),
                  pinned: true,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.smart_toy_outlined, size: 20),
                      tooltip: 'CLUBSO Assistant',
                      onPressed: () =>
                          context.pushNamed(RouteNames.aiAssistant),
                    ),
                  ],
                ),

                // Search bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: 'Search clubs and events…',
                        filled: true,
                        fillColor: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.06),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.greyDark,
                          size: 20,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close,
                                  size: 18,
                                  color: AppColors.greyDark,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(50)),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(50)),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(50)),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                ),

                // Filter pills
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 34,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: _DiscoverEventFilter.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final filter = _DiscoverEventFilter.values[i];
                        final selected = _selectedFilter == filter;
                        return _FilterPill(
                          label: filter.label,
                          selected: selected,
                          onTap: () => setState(() => _selectedFilter = filter),
                        );
                      },
                    ),
                  ),
                ),

                // Suggested Events header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: _SectionHeader(title: 'Suggested Events'),
                  ),
                ),

                // Suggested Events list
                if (eventState.isLoading && eventState.events.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.brand,
                        ),
                      ),
                    ),
                  )
                else if (filteredEvents.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Text(
                        'No ${_selectedFilter.label.toLowerCase()} right now.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final event = suggestedEvents[index];
                      final isLast = index == suggestedEvents.length - 1;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          isLast ? 0 : 10,
                        ),
                        child: EventDiscoverCard(event: event),
                      );
                    }, childCount: suggestedEvents.length),
                  ),

                // From Your Clubs header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                    child: _SectionHeader(title: 'From Your Clubs'),
                  ),
                ),

                // From Your Clubs list
                if (activeMembershipsAsync.isLoading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.brand,
                        ),
                      ),
                    ),
                  )
                else if (myClubEvents.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        'No matching events from your clubs yet.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final event = myClubEvents[index];
                      final isLast = index == myClubEvents.length - 1;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          isLast ? 0 : 10,
                        ),
                        child: EventDiscoverCard(event: event),
                      );
                    }, childCount: myClubEvents.length),
                  ),

                // Explore Clubs header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                    child: _SectionHeader(title: 'Explore Clubs'),
                  ),
                ),

                // Explore Clubs compact list
                if (clubState.isLoading && clubState.clubs.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.brand,
                        ),
                      ),
                    ),
                  )
                else if (exploreClubs.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        'No clubs available right now.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final club = exploreClubs[index];
                      final isLast = index == exploreClubs.length - 1;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          isLast ? 0 : 10,
                        ),
                        child: _ClubCompactCard(club: club),
                      );
                    }, childCount: exploreClubs.length),
                  ),

                if (eventState.errorMessage != null ||
                    clubState.errorMessage != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Text(
                        eventState.errorMessage ?? clubState.errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            ),
          ),
          Positioned(
            top: kToolbarHeight + MediaQuery.of(context).padding.top,
            left: 0,
            right: 0,
            height: 56,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.2, 0.4, 0.6, 0.75, 0.875, 1.0],
                    colors: [
                      Theme.of(context).scaffoldBackgroundColor.withValues(
                        alpha: _gradientOpacity * 1.0,
                      ),
                      Theme.of(context).scaffoldBackgroundColor.withValues(
                        alpha: _gradientOpacity * 0.72,
                      ),
                      Theme.of(context).scaffoldBackgroundColor.withValues(
                        alpha: _gradientOpacity * 0.47,
                      ),
                      Theme.of(context).scaffoldBackgroundColor.withValues(
                        alpha: _gradientOpacity * 0.25,
                      ),
                      Theme.of(context).scaffoldBackgroundColor.withValues(
                        alpha: _gradientOpacity * 0.11,
                      ),
                      Theme.of(context).scaffoldBackgroundColor.withValues(
                        alpha: _gradientOpacity * 0.03,
                      ),
                      Theme.of(
                        context,
                      ).scaffoldBackgroundColor.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
        ],
      ],
    );
  }
}

// ── Filter Pill ───────────────────────────────────────────────────────────────

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 220),
        builder: (context, t, _) {
          final cs = Theme.of(context).colorScheme;
          final borderColor = Color.lerp(AppColors.grey, AppColors.brand, t)!;
          final textColor = Color.lerp(cs.onSurface, AppColors.brandDark, t)!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Stack(
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'PretendardVariable',
                    fontVariations: [FontVariation('wght', 600)],
                    fontSize: 13,
                    color: Colors.transparent,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'PretendardVariable',
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: 13,
                    color: textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Event Discover Card ───────────────────────────────────────────────────────

class _EventDiscoverCard extends StatelessWidget {
  const _EventDiscoverCard({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVolunteer = event.eventType == EventType.volunteer;
    final chipColor = isVolunteer ? AppColors.info : AppColors.success;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.pushNamed(
          RouteNames.eventDetail,
          pathParameters: {'id': event.id},
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.brandLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isVolunteer
                        ? Icons.volunteer_activism_outlined
                        : Icons.event_outlined,
                    color: AppColors.brandDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_formatDate(event.startTime)} · ${_formatTime(event.startTime)}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: chipColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(color: chipColor, width: 1),
                  ),
                  child: Text(
                    isVolunteer ? 'Volunteer' : 'Open',
                    style: const TextStyle(
                      fontFamily: 'PretendardVariable',
                      fontVariations: [FontVariation('wght', 600)],
                      fontSize: 12,
                    ).copyWith(color: chipColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              event.clubName ?? 'University Event',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.greyDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) => DateFormat('d MMM').format(dt.toLocal());
  String _formatTime(DateTime dt) => DateFormat('HH:mm').format(dt.toLocal());
}

// ── Club Compact Card ─────────────────────────────────────────────────────────

class _ClubCompactCard extends StatelessWidget {
  const _ClubCompactCard({required this.club});

  final ClubModel club;

  String _initials(String name) {
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => context.pushNamed(
        RouteNames.clubDetail,
        pathParameters: {'id': club.id},
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.grey),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.brandLight,
              backgroundImage: club.logoUrl != null
                  ? CachedNetworkImageProvider(club.logoUrl!)
                  : null,
              child: club.logoUrl == null
                  ? Text(
                      _initials(club.name),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.brandDark,
                        fontSize: 13,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    club.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${club.category} · ${club.memberCount} members',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.greyDark),
          ],
        ),
      ),
    );
  }
}
