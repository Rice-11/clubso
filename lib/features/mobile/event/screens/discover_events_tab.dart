library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/event_model.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

class DiscoverEventsTab extends ConsumerStatefulWidget {
  const DiscoverEventsTab({super.key});

  @override
  ConsumerState<DiscoverEventsTab> createState() => _DiscoverEventsTabState();
}

class _DiscoverEventsTabState extends ConsumerState<DiscoverEventsTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profile = ref.read(profileProvider).profile;
      if (profile != null) {
        ref.read(discoverEventsProvider.notifier).load(profile.universityId);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(discoverEventsProvider);

    return Column(
      children: [
        TabBar(
          controller: _tabController,
          labelColor: AppColors.brand,
          unselectedLabelColor: AppColors.greyDark,
          indicatorColor: AppColors.brand,
          tabs: const [
            Tab(text: 'Events'),
            Tab(text: 'Volunteer'),
          ],
          onTap: (i) => ref
              .read(discoverEventsProvider.notifier)
              .filterByType(i == 0 ? EventType.event : EventType.volunteer),
        ),
        Expanded(
          child: state.isLoading && state.events.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                )
              : state.events.isEmpty
              ? const Center(
                  child: Text(
                    'No events found',
                    style: TextStyle(color: AppColors.greyDark),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () async {
                    final profile = ref.read(profileProvider).profile;
                    if (profile != null) {
                      await ref
                          .read(discoverEventsProvider.notifier)
                          .load(profile.universityId);
                    }
                  },
                  color: AppColors.brand,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.events.length,
                    itemBuilder: (_, i) => _EventCard(event: state.events[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVolunteer = event.eventType == EventType.volunteer;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushNamed(
          RouteNames.eventDetail,
          pathParameters: {'id': event.id},
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.imageUrl != null)
              SizedBox(
                height: 140,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: event.imageUrl!,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                height: 60,
                color: AppColors.brandLight,
                alignment: Alignment.center,
                child: Icon(
                  isVolunteer ? Icons.volunteer_activism : Icons.event,
                  color: AppColors.brand,
                  size: 28,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (isVolunteer)
                        Container(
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
                              fontSize: 10,
                              color: AppColors.info,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (event.status == EventStatus.delayed) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Delayed',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.warning,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 12,
                        color: AppColors.greyDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        DateFormat(
                          'E, d MMM · HH:mm',
                        ).format(event.startTime.toLocal()),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                  if (event.venueName != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: AppColors.greyDark,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.venueName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.greyDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        event.clubName ?? '',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.brandDark,
                        ),
                      ),
                      Text(
                        event.isFull
                            ? 'Full'
                            : '${event.availableSpots} spots left',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: event.isFull
                              ? AppColors.danger
                              : AppColors.success,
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
    );
  }
}
