/// Preview: Discover Search — static replica.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_club_detail.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

typedef _ClubData = ({
  String name,
  String category,
  String description,
});

typedef _EventData = ({
  String title,
  String date,
  String status,
  bool isVolunteer,
});

const _kMockClubs = <_ClubData>[
  (
    name: 'Computer Science Society',
    category: 'Academic',
    description: 'A student-led society for CS enthusiasts.',
  ),
  (
    name: 'Photography Club',
    category: 'Arts',
    description: 'Explore the art of photography with fellow enthusiasts.',
  ),
  (
    name: 'Debate Society',
    category: 'Cultural',
    description: 'Sharpen your critical thinking and public speaking skills.',
  ),
  (
    name: 'Football Club',
    category: 'Sports',
    description: 'Join the university football team and compete.',
  ),
  (
    name: 'Music Society',
    category: 'Arts',
    description: 'For students passionate about music performance.',
  ),
];

const _kMockEvents = <_EventData>[
  (
    title: 'Hackathon 2024',
    date: 'Sat, 15 Mar 2024',
    status: 'Published',
    isVolunteer: false,
  ),
  (
    title: 'Photography Workshop',
    date: 'Wed, 20 Mar 2024',
    status: 'Published',
    isVolunteer: false,
  ),
  (
    title: 'Tree Planting Drive',
    date: 'Fri, 22 Mar 2024',
    status: 'Published',
    isVolunteer: true,
  ),
];

class PreviewDiscoverSearch extends StatefulWidget {
  const PreviewDiscoverSearch({super.key});

  @override
  State<PreviewDiscoverSearch> createState() => _PreviewDiscoverSearchState();
}

class _PreviewDiscoverSearchState extends State<PreviewDiscoverSearch> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Object> get _results {
    if (_query.isEmpty) {
      return [..._kMockClubs, ..._kMockEvents];
    }
    final q = _query.toLowerCase();
    final clubs = _kMockClubs
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.description.toLowerCase().contains(q) ||
              c.category.toLowerCase().contains(q),
        )
        .toList();
    final events = _kMockEvents
        .where(
          (e) =>
              e.title.toLowerCase().contains(q) ||
              e.date.toLowerCase().contains(q),
        )
        .toList();
    return [...clubs, ...events];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = _results;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Search clubs and events…',
            border: InputBorder.none,
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
        ),
      ),
      body: results.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.search_off, size: 56, color: AppColors.grey),
                  const SizedBox(height: 12),
                  Text(
                    _query.isEmpty
                        ? 'Start typing to search'
                        : 'No results for "$_query"',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    'Results',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.greyDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (_, i) {
                      final item = results[i];
                      if (item is _ClubData) {
                        return _ClubResult(club: item);
                      }
                      return _EventResult(event: item as _EventData);
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

// ── Club result row ───────────────────────────────────────────────────────────

class _ClubResult extends StatelessWidget {
  const _ClubResult({required this.club});

  final _ClubData club;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Container(
            color: AppColors.brandLight,
            alignment: Alignment.center,
            child: Text(
              club.name[0].toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.brand,
              ),
            ),
          ),
        ),
      ),
      title: Text(
        club.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        club.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _StatusChip(label: club.category, color: AppColors.success),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PreviewClubDetail()),
      ),
    );
  }
}

// ── Event result row ──────────────────────────────────────────────────────────

class _EventResult extends StatelessWidget {
  const _EventResult({required this.event});

  final _EventData event;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Container(
            color: AppColors.brandLight,
            alignment: Alignment.center,
            child: Icon(
              event.isVolunteer
                  ? Icons.volunteer_activism
                  : Icons.event_outlined,
              color: AppColors.brand,
            ),
          ),
        ),
      ),
      title: Text(
        event.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        event.date,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _StatusChip(label: event.status, color: AppColors.success),
      onTap: () {},
    );
  }
}

// ── Status chip ───────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
