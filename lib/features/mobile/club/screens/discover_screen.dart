library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/club_model.dart';
import '../providers/providers.dart';
import '../../event/models/event_model.dart';
import '../../event/providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    final profile = ref.read(profileProvider).profile;
    if (profile != null) {
      ref.read(discoverClubsProvider.notifier).load(profile.universityId);
      ref.read(discoverEventsProvider.notifier).load(profile.universityId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubState = ref.watch(discoverClubsProvider);
    final eventState = ref.watch(discoverEventsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => _load(),
        color: AppColors.brand,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              title: const Text('Discover'),
              centerTitle: false,
              floating: true,
              snap: true,
              actions: [
                IconButton(
                  icon: const Icon(Icons.smart_toy_outlined),
                  tooltip: 'CLUBSO Assistant',
                  onPressed: () => context.pushNamed(RouteNames.aiAssistant),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Search bar (tap → search screen) ───────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: GestureDetector(
                      onTap: () => context.pushNamed(RouteNames.discoverSearch),
                      child: AbsorbPointer(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search clubs and events…',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: const Icon(Icons.tune_rounded),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // ── Clubs ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Text(
                      'Clubs',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 184,
                    child: clubState.isLoading && clubState.clubs.isEmpty
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.brand,
                            ),
                          )
                        : clubState.clubs.isEmpty
                        ? const Center(
                            child: Text(
                              'No clubs yet',
                              style: TextStyle(color: AppColors.greyDark),
                            ),
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            itemCount: clubState.clubs.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (_, i) =>
                                _ClubCard(club: clubState.clubs[i]),
                          ),
                  ),

                  const SizedBox(height: 28),

                  // ── Events ─────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Text(
                      'Events',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 224,
                    child: eventState.isLoading && eventState.events.isEmpty
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.brand,
                            ),
                          )
                        : eventState.events.isEmpty
                        ? const Center(
                            child: Text(
                              'No events yet',
                              style: TextStyle(color: AppColors.greyDark),
                            ),
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            itemCount: eventState.events.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (_, i) =>
                                _EventCard(event: eventState.events[i]),
                          ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Club Card — square, horizontal scroll item
// ══════════════════════════════════════════════════════════════════════════

class _ClubCard extends StatelessWidget {
  const _ClubCard({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 132,
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () => context.pushNamed(
            RouteNames.clubDetail,
            pathParameters: {'id': club.id},
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo / initial
              SizedBox(
                height: 100,
                width: double.infinity,
                child: club.logoUrl != null
                    ? CachedNetworkImage(
                        imageUrl: club.logoUrl!,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: AppColors.brandLight,
                        alignment: Alignment.center,
                        child: Text(
                          club.name.isNotEmpty
                              ? club.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: AppColors.brand,
                          ),
                        ),
                      ),
              ),
              // Name + category + member count
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      club.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      club.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.people_outline,
                          size: 11,
                          color: AppColors.greyDark,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${club.memberCount}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.greyDark,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// Event Card — portrait, horizontal scroll item
// ══════════════════════════════════════════════════════════════════════════

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVolunteer = event.eventType == EventType.volunteer;

    return SizedBox(
      width: 152,
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () => context.pushNamed(
            RouteNames.eventDetail,
            pathParameters: {'id': event.id},
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Event image / placeholder
              SizedBox(
                height: 120,
                width: double.infinity,
                child: event.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: event.imageUrl!,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: AppColors.brandLight,
                        alignment: Alignment.center,
                        child: Icon(
                          isVolunteer
                              ? Icons.volunteer_activism
                              : Icons.event_outlined,
                          color: AppColors.brand,
                          size: 32,
                        ),
                      ),
              ),
              // Info
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isVolunteer)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Volunteer',
                          style: TextStyle(
                            fontSize: 9,
                            color: AppColors.info,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 11,
                          color: AppColors.greyDark,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            DateFormat(
                              'd MMM · HH:mm',
                            ).format(event.startTime.toLocal()),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.greyDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
