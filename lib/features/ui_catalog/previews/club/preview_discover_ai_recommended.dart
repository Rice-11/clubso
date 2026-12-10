/// Compares four event-first layout ideas for the Discover screen.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

typedef _ClubData = ({String name, String category, int members, String blurb});

typedef _EventData = ({
  String title,
  String date,
  String time,
  String club,
  bool isVolunteer,
  String tag,
});

typedef _RecommendationData = ({
  String title,
  String subtitle,
  String label,
  IconData icon,
  Color tint,
});

const _kMockClubs = <_ClubData>[
  (
    name: 'Computer Science Society',
    category: 'Academic',
    members: 248,
    blurb: 'Hackathons, coding workshops, and industry sharing sessions.',
  ),
  (
    name: 'Photography Club',
    category: 'Arts',
    members: 87,
    blurb: 'Photo walks, editing workshops, and exhibition projects.',
  ),
  (
    name: 'Debate Society',
    category: 'Cultural',
    members: 63,
    blurb: 'Public speaking drills and inter-varsity debate training.',
  ),
  (
    name: 'Football Club',
    category: 'Sports',
    members: 124,
    blurb: 'Weekly training, friendly matches, and campus tournaments.',
  ),
  (
    name: 'Music Society',
    category: 'Arts',
    members: 56,
    blurb: 'Jam nights, performances, and beginner instrument circles.',
  ),
  (
    name: 'Volunteer Circle',
    category: 'Service',
    members: 92,
    blurb: 'Community drives, outreach events, and charity initiatives.',
  ),
];

const _kMockEvents = <_EventData>[
  (
    title: 'Hackathon 2026 Kickoff',
    date: '15 Apr',
    time: '09:00',
    club: 'Computer Science Society',
    isVolunteer: false,
    tag: 'Tech',
  ),
  (
    title: 'Portrait Lighting Workshop',
    date: '18 Apr',
    time: '14:00',
    club: 'Photography Club',
    isVolunteer: false,
    tag: 'Workshop',
  ),
  (
    title: 'Campus Clean-up Drive',
    date: '20 Apr',
    time: '08:00',
    club: 'Volunteer Circle',
    isVolunteer: true,
    tag: 'Volunteer',
  ),
  (
    title: 'Inter-Club Debate Clash',
    date: '24 Apr',
    time: '10:30',
    club: 'Debate Society',
    isVolunteer: false,
    tag: 'Competition',
  ),
  (
    title: 'Football Friendly Match',
    date: '26 Apr',
    time: '17:00',
    club: 'Football Club',
    isVolunteer: false,
    tag: 'Sports',
  ),
  (
    title: 'Open Mic Night',
    date: '28 Apr',
    time: '19:30',
    club: 'Music Society',
    isVolunteer: false,
    tag: 'Social',
  ),
];

const _kRecommendations = <_RecommendationData>[
  (
    title: 'Campus Clean-up Drive',
    subtitle: 'Event · 20 Apr · 08:00',
    label: 'Volunteer',
    icon: Icons.volunteer_activism_outlined,
    tint: AppColors.info,
  ),
  (
    title: 'Hackathon 2026 Kickoff',
    subtitle: 'Event · 15 Apr · 09:00',
    label: 'Trending',
    icon: Icons.local_fire_department_outlined,
    tint: AppColors.warning,
  ),
  (
    title: 'Computer Science Society',
    subtitle: 'Club · Academic · 248 members',
    label: 'Club',
    icon: Icons.groups_outlined,
    tint: AppColors.brandDark,
  ),
];

const _kEventFilters = <String>[
  'All Events',
  'This Week',
  'Volunteer',
  'Workshops',
  'Sports',
  'Evening',
];

const _kQuickFilters = <String>[
  'Today',
  'This Week',
  'Popular',
  'Volunteer',
  'Beginner Friendly',
];

String _clubInitials(String name) {
  final words = name.split(' ').where((word) => word.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) return words.first[0].toUpperCase();
  return (words[0][0] + words[1][0]).toUpperCase();
}

class PreviewDiscoverLayoutEventFirstTimeline extends StatelessWidget {
  const PreviewDiscoverLayoutEventFirstTimeline({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover (AI · Event-First Timeline)')),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: _PreviewSearchField(),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: _ClubDiscoveryCue(
                title: 'Also browse clubs',
                subtitle: 'Tap into the club lane below anytime',
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _SectionHeader(
                title: 'Upcoming Events',
                subtitle: 'Primary discovery lane with vertical timeline flow',
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final event = _kMockEvents[index];
                final isLast = index == _kMockEvents.length - 1;
                return Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                  child: _EventTimelineCard(event: event),
                );
              }, childCount: _kMockEvents.length),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _SectionHeader(
                title: 'Clubs (Secondary)',
                subtitle: 'Kept accessible without dominating navigation',
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.08,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final club = _kMockClubs[index];
                return _ClubGridCard(club: club);
              }, childCount: 4),
            ),
          ),
        ],
      ),
    );
  }
}

class PreviewDiscoverLayoutEventFilterRail extends StatelessWidget {
  const PreviewDiscoverLayoutEventFilterRail({super.key});

  @override
  Widget build(BuildContext context) {
    final fromMyClubs = _kMockEvents
        .where(
          (event) =>
              event.club == 'Computer Science Society' ||
              event.club == 'Photography Club',
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Discover (AI · Event Filter Rail)')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: _PreviewSearchField(),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _ClubDiscoveryCue(
              title: 'Clubs are available',
              subtitle:
                  'Use "From Your Clubs" and "Explore Clubs" sections below',
            ),
          ),
          SizedBox(
            height: 34,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemBuilder: (context, index) => _FilterPill(
                label: _kEventFilters[index],
                selected: index == 0,
              ),
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemCount: _kEventFilters.length,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                const _SectionHeader(
                  title: 'Suggested Events',
                  subtitle: 'Fast event browsing with simple filter pivots',
                ),
                const SizedBox(height: 10),
                for (final event in _kMockEvents.take(4)) ...[
                  _EventFeatureCard(event: event),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 12),
                const _SectionHeader(
                  title: 'From Your Clubs',
                  subtitle: 'Events from clubs you already follow',
                ),
                const SizedBox(height: 10),
                for (final event in fromMyClubs) ...[
                  _EventListCard(event: event),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 12),
                const _SectionHeader(
                  title: 'Clubs to Explore Later',
                  subtitle: 'Optional, lower-priority discovery lane',
                ),
                const SizedBox(height: 10),
                for (final club in _kMockClubs.take(2)) ...[
                  _ClubCompactCard(club: club),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PreviewDiscoverLayoutEventAgenda extends StatelessWidget {
  const PreviewDiscoverLayoutEventAgenda({super.key});

  @override
  Widget build(BuildContext context) {
    final agenda = <String, List<_EventData>>{};
    for (final event in _kMockEvents) {
      agenda.putIfAbsent(event.date, () => <_EventData>[]).add(event);
    }
    final days = agenda.keys.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Discover (AI · Event Agenda)')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: _PreviewSearchField(),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _ClubDiscoveryCue(
              title: 'Want clubs too?',
              subtitle: 'Clubs remain visible after the date agenda',
            ),
          ),
          SizedBox(
            height: 34,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemBuilder: (context, index) =>
                  _FilterPill(label: days[index], selected: index == 0),
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemCount: days.length,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                const _SectionHeader(
                  title: 'Next 7 Days',
                  subtitle: 'Date-first agenda for rapid event decisions',
                ),
                const SizedBox(height: 10),
                for (int i = 0; i < days.length; i++) ...[
                  _AgendaDayCard(
                    day: days[i],
                    events: agenda[days[i]]!,
                    highlighted: i == 0,
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 12),
                const _SectionHeader(
                  title: 'Clubs (After Agenda)',
                  subtitle: 'Secondary lane once event planning is done',
                ),
                const SizedBox(height: 10),
                for (final club in _kMockClubs.take(2)) ...[
                  _ClubCompactCard(club: club),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PreviewDiscoverLayoutGroupedSections extends StatelessWidget {
  const PreviewDiscoverLayoutGroupedSections({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover (AI · Flexible Grouped)')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const _PreviewSearchField(),
          const SizedBox(height: 10),
          const _ClubDiscoveryCue(
            title: 'Events first, clubs still one scroll away',
            subtitle: 'Club exploration stays visible in the lower lane',
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kQuickFilters
                .map((filter) => _FilterPill(label: filter, selected: false))
                .toList(),
          ),
          const SizedBox(height: 18),
          const _SectionHeader(
            title: 'Live & Soon',
            subtitle: 'Event-first grouping with minimal navigation friction',
          ),
          const SizedBox(height: 10),
          for (final event in _kMockEvents.take(3)) ...[
            _EventFeatureCard(event: event),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
          const _SectionHeader(
            title: 'Recommended Mix',
            subtitle: 'Blend events first, then relevant clubs',
          ),
          const SizedBox(height: 10),
          for (final item in _kRecommendations) ...[
            _RecommendationCard(item: item),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 12),
          const _SectionHeader(
            title: 'Explore Clubs (Optional)',
            subtitle: 'Available when users actively want to browse clubs',
          ),
          const SizedBox(height: 10),
          for (final club in _kMockClubs.skip(2).take(3)) ...[
            _ClubCompactCard(club: club),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ClubDiscoveryCue extends StatelessWidget {
  const _ClubDiscoveryCue({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.brandLight.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.groups_outlined,
              size: 18,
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
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AgendaDayCard extends StatelessWidget {
  const _AgendaDayCard({
    required this.day,
    required this.events,
    required this.highlighted,
  });

  final String day;
  final List<_EventData> events;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = highlighted
        ? AppColors.brand.withValues(alpha: 0.45)
        : AppColors.grey;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _FilterPill(label: day, selected: highlighted),
              const Spacer(),
              Text(
                '${events.length} events',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < events.length; i++) ...[
            _EventListCard(event: events[i]),
            if (i < events.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _PreviewSearchField extends StatelessWidget {
  const _PreviewSearchField();

  @override
  Widget build(BuildContext context) {
    return TextField(
      enabled: false,
      decoration: InputDecoration(
        hintText: 'Search clubs and events…',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: const Icon(Icons.tune_rounded),
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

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
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: theme.textTheme.labelMedium?.copyWith(
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final background = selected
        ? AppColors.brand.withValues(alpha: 0.18)
        : AppColors.grey.withValues(alpha: 0.5);
    final textColor = selected ? AppColors.brandDark : AppColors.greyDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected
              ? AppColors.brand.withValues(alpha: 0.45)
              : AppColors.grey,
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EventTimelineCard extends StatelessWidget {
  const _EventTimelineCard({required this.event});

  final _EventData event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = event.isVolunteer ? AppColors.info : AppColors.brandDark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              event.isVolunteer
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
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${event.date} · ${event.time} · ${event.club}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        event.isVolunteer ? 'Volunteer' : event.tag,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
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
    );
  }
}

class _EventFeatureCard extends StatelessWidget {
  const _EventFeatureCard({required this.event});

  final _EventData event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chipColor = event.isVolunteer ? AppColors.info : AppColors.success;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey),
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
                  event.isVolunteer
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
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${event.date} · ${event.time}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: chipColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  event.isVolunteer ? 'Volunteer' : 'Open',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: chipColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            event.club,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventListCard extends StatelessWidget {
  const _EventListCard({required this.event});

  final _EventData event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.event_outlined,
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
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${event.date} · ${event.time} · ${event.club}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClubGridCard extends StatelessWidget {
  const _ClubGridCard({required this.club});

  final _ClubData club;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              _clubInitials(club.name),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.brandDark,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            club.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${club.category} · ${club.members} members',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClubCompactCard extends StatelessWidget {
  const _ClubCompactCard({required this.club});

  final _ClubData club;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.brandLight,
            child: Text(
              _clubInitials(club.name),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.brandDark,
              ),
            ),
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
                  club.blurb,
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
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.item});

  final _RecommendationData item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.tint.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, color: item.tint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: item.tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              item.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: item.tint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
