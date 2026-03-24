/// Preview: Discover (Tab) — static replica with mock clubs/events.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_club_detail.dart';
import 'preview_discover_search.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

const _kMockClubs = [
  (
    name: 'Computer Science Society',
    category: 'Academic',
    memberCount: 248,
  ),
  (
    name: 'Photography Club',
    category: 'Arts',
    memberCount: 87,
  ),
  (
    name: 'Debate Society',
    category: 'Cultural',
    memberCount: 63,
  ),
  (
    name: 'Football Club',
    category: 'Sports',
    memberCount: 124,
  ),
  (
    name: 'Music Society',
    category: 'Arts',
    memberCount: 56,
  ),
];

const _kMockEvents = [
  (
    title: 'Hackathon 2024',
    date: '15 Mar · 09:00',
    isVolunteer: false,
  ),
  (
    title: 'Photography Workshop',
    date: '20 Mar · 14:00',
    isVolunteer: false,
  ),
  (
    title: 'Tree Planting Drive',
    date: '22 Mar · 08:00',
    isVolunteer: true,
  ),
  (
    title: 'Inter-Club Debate',
    date: '28 Mar · 10:00',
    isVolunteer: false,
  ),
];

class PreviewDiscover extends StatelessWidget {
  const PreviewDiscover({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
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
                onPressed: () {},
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search bar (tap → search screen)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PreviewDiscoverSearch(),
                      ),
                    ),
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

                // Clubs section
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
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    itemCount: _kMockClubs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => _ClubCard(club: _kMockClubs[i]),
                  ),
                ),

                const SizedBox(height: 28),

                // Events section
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
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    itemCount: _kMockEvents.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => _EventCard(event: _kMockEvents[i]),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Club card ─────────────────────────────────────────────────────────────────

typedef _ClubData = ({String name, String category, int memberCount});

class _ClubCard extends StatelessWidget {
  const _ClubCard({required this.club});

  final _ClubData club;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 132,
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PreviewClubDetail()),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo placeholder
              SizedBox(
                height: 100,
                width: double.infinity,
                child: Container(
                  color: AppColors.brandLight,
                  alignment: Alignment.center,
                  child: Text(
                    club.name[0].toUpperCase(),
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

// ── Event card ────────────────────────────────────────────────────────────────

typedef _EventData = ({String title, String date, bool isVolunteer});

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final _EventData event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 152,
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: InkWell(
          onTap: () {},
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Event image placeholder
              SizedBox(
                height: 120,
                width: double.infinity,
                child: Container(
                  color: AppColors.brandLight,
                  alignment: Alignment.center,
                  child: Icon(
                    event.isVolunteer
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
                    if (event.isVolunteer)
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
                            event.date,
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
