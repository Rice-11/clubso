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

/// Full-screen search across clubs and events.
///
/// Reads from the already-loaded [discoverClubsProvider] and
/// [discoverEventsProvider] — no extra network calls.
class DiscoverSearchScreen extends ConsumerStatefulWidget {
  const DiscoverSearchScreen({super.key});

  @override
  ConsumerState<DiscoverSearchScreen> createState() =>
      _DiscoverSearchScreenState();
}

class _DiscoverSearchScreenState
    extends ConsumerState<DiscoverSearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Object> _results(List<ClubModel> clubs, List<EventModel> events) {
    if (_query.isEmpty) return [...clubs, ...events];
    final q = _query.toLowerCase();
    final clubs_ = clubs.where((c) =>
        c.name.toLowerCase().contains(q) ||
        c.description.toLowerCase().contains(q) ||
        c.category.toLowerCase().contains(q));
    final events_ = events.where((e) =>
        e.title.toLowerCase().contains(q) ||
        e.description.toLowerCase().contains(q));
    return [...clubs_, ...events_];
  }

  @override
  Widget build(BuildContext context) {
    final clubState = ref.watch(discoverClubsProvider);
    final eventState = ref.watch(discoverEventsProvider);

    final isLoading = (clubState.isLoading && clubState.clubs.isEmpty) ||
        (eventState.isLoading && eventState.events.isEmpty);

    final results = _results(clubState.clubs, eventState.events);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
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
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand))
          : results.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.search_off,
                          size: 56, color: AppColors.grey),
                      const SizedBox(height: 12),
                      Text(
                        _query.isEmpty
                            ? 'Start typing to search'
                            : 'No results for "$_query"',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: AppColors.greyDark),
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
                          return item is ClubModel
                              ? _ClubResult(club: item)
                              : _EventResult(event: item as EventModel);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

// ── Club result row ───────────────────────────────────────────────────────

class _ClubResult extends StatelessWidget {
  const _ClubResult({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 48,
          height: 48,
          child: club.logoUrl != null
              ? CachedNetworkImage(
                  imageUrl: club.logoUrl!,
                  fit: BoxFit.cover,
                )
              : Container(
                  color: AppColors.brandLight,
                  alignment: Alignment.center,
                  child: Text(
                    club.name.isNotEmpty ? club.name[0].toUpperCase() : '?',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.brand),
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
      trailing: _StatusChip(
        label: club.category,
        color: AppColors.success,
      ),
      onTap: () => context.pushNamed(
        RouteNames.clubDetail,
        pathParameters: {'id': club.id},
      ),
    );
  }
}

// ── Event result row ──────────────────────────────────────────────────────

class _EventResult extends StatelessWidget {
  const _EventResult({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    switch (event.status) {
      case EventStatus.published:
        statusColor = AppColors.success;
      case EventStatus.delayed:
        statusColor = AppColors.warning;
      case EventStatus.cancelled:
        statusColor = AppColors.danger;
      default:
        statusColor = AppColors.greyDark;
    }

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 48,
          height: 48,
          child: event.imageUrl != null
              ? CachedNetworkImage(
                  imageUrl: event.imageUrl!,
                  fit: BoxFit.cover,
                )
              : Container(
                  color: AppColors.brandLight,
                  alignment: Alignment.center,
                  child: Icon(
                    event.eventType == EventType.volunteer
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
        DateFormat('E, d MMM yyyy').format(event.startTime.toLocal()),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _StatusChip(
        label: event.status.displayLabel,
        color: statusColor,
      ),
      onTap: () => context.pushNamed(
        RouteNames.eventDetail,
        pathParameters: {'id': event.id},
      ),
    );
  }
}

// ── Shared status chip ────────────────────────────────────────────────────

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
