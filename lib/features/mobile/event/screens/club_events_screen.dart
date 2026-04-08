library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../club/providers/providers.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/event_model.dart';
import '../providers/providers.dart';

class ClubEventsScreen extends ConsumerStatefulWidget {
  const ClubEventsScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubEventsScreen> createState() => _ClubEventsScreenState();
}

class _ClubEventsScreenState extends ConsumerState<ClubEventsScreen> {
  String _searchQuery = '';

  /// Filter by event type: null = all, true = regular, false = volunteer.
  EventType? _typeFilter;

  /// When true, shows the Past Events view (completed / cancelled / rejected).
  bool _pastEventsMode = false;

  void _showFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter by Type',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _FilterChip(
                label: 'All Events',
                selected: _typeFilter == null,
                onTap: () {
                  setState(() => _typeFilter = null);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 8),
              _FilterChip(
                label: 'Regular Events',
                selected: _typeFilter == EventType.event,
                onTap: () {
                  setState(() => _typeFilter = EventType.event);
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 8),
              _FilterChip(
                label: 'Volunteer Events',
                selected: _typeFilter == EventType.volunteer,
                onTap: () {
                  setState(() => _typeFilter = EventType.volunteer);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final eventsAsync = ref.watch(clubEventsProvider(widget.clubId));

    // ── Role check: only committee and above can create events ───────────
    final profile = ref.watch(profileProvider).profile;
    final membershipAsync = profile != null
        ? ref.watch(
            clubMembershipProvider((
              clubId: widget.clubId,
              profileId: profile.profileId,
            )),
          )
        : null;
    final canCreate =
        membershipAsync?.asData?.value?.role.canManageClub ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(_pastEventsMode ? 'Past Events' : 'Event Management'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.history_rounded,
              size: 20,
              color: _pastEventsMode ? AppColors.brand : null,
            ),
            tooltip: _pastEventsMode ? 'Back to Active' : 'Past Events',
            onPressed: () => setState(() => _pastEventsMode = !_pastEventsMode),
          ),
          IconButton(
            icon: const Icon(Icons.table_chart_outlined, size: 20),
            tooltip: 'Venue Timetable',
            onPressed: () => context.pushNamed(RouteNames.venueTimetable),
          ),
        ],
      ),
      // ── "Create Event" only for committee and above ──────────────────────
      bottomNavigationBar: canCreate
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: AppFilledButton(
                  onPressed: () => context.pushNamed(
                    RouteNames.createEvent,
                    queryParameters: {'clubId': widget.clubId},
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add),
                      SizedBox(width: 8),
                      Text('Create Event'),
                    ],
                  ),
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          // ── Search + filter row ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search',
                      prefixIcon: Icon(
                        Icons.search,
                        size: 20,
                        color: theme.colorScheme.onSurface,
                      ),
                      filled: true,
                      fillColor: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(50)),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(50)),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(50)),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Filter button — separate from the search bar
                GestureDetector(
                  onTap: _showFilterSheet,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _typeFilter != null
                          ? AppColors.brandLight
                          : theme.colorScheme.onSurface.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                      border: _typeFilter != null
                          ? Border.all(color: AppColors.brand)
                          : null,
                    ),
                    child: Icon(
                      Icons.tune_outlined,
                      size: 20,
                      color: _typeFilter != null
                          ? AppColors.brandDark
                          : AppColors.greyDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // ── Event list ────────────────────────────────────────────────
          Expanded(
            child: RefreshIndicator(
              color: AppColors.brand,
              onRefresh: () async =>
                  ref.invalidate(clubEventsProvider(widget.clubId)),
              child: eventsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                ),
                error: (e, _) => Center(
                  child: Text(
                    'Failed to load events',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                data: (events) => _EventList(
                  clubId: widget.clubId,
                  events: events,
                  searchQuery: _searchQuery,
                  typeFilter: _typeFilter,
                  pastEventsMode: _pastEventsMode,
                  canCreate: canCreate,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Filter chip for the bottom sheet
// ─────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandLight : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.brand : AppColors.grey,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            color: selected ? AppColors.brandDark : null,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Grouped event list
// ─────────────────────────────────────────

class _EventList extends StatelessWidget {
  const _EventList({
    required this.clubId,
    required this.events,
    required this.searchQuery,
    required this.typeFilter,
    required this.pastEventsMode,
    required this.canCreate,
  });

  final String clubId;
  final List<EventModel> events;
  final String searchQuery;
  final EventType? typeFilter;
  final bool pastEventsMode;
  final bool canCreate;

  @override
  Widget build(BuildContext context) {
    // Apply search + type filter
    var filtered = events.where((e) {
      final matchesSearch =
          searchQuery.isEmpty ||
          e.title.toLowerCase().contains(searchQuery.toLowerCase());
      final matchesType = typeFilter == null || e.eventType == typeFilter;
      return matchesSearch && matchesType;
    }).toList();

    if (pastEventsMode) {
      return _buildPastEventsView(context, filtered);
    }
    return _buildActiveView(context, filtered, canCreate: canCreate);
  }

  // ── Past Events view ──────────────────────────────────────────────────

  Widget _buildPastEventsView(BuildContext context, List<EventModel> filtered) {
    final past = filtered.where((e) => e.status.isClosed).toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime));

    if (past.isEmpty) {
      return _EmptyState(
        icon: Icons.history,
        title: searchQuery.isNotEmpty
            ? 'No past events match your search'
            : 'No past events',
        subtitle: searchQuery.isEmpty
            ? 'Completed, cancelled and rejected events will appear here.'
            : null,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: past.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, color: AppColors.grey),
      itemBuilder: (_, i) => _EventManagementCard(event: past[i]),
    );
  }

  // ── Active Events view (grouped sections) ─────────────────────────────

  Widget _buildActiveView(
    BuildContext context,
    List<EventModel> filtered, {
    bool canCreate = false,
  }) {
    final accepted = filtered.where((e) => e.status.isAccepted).toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    final underReview =
        filtered.where((e) => e.status == EventStatus.pendingApproval).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final needsChanges = filtered
        .where((e) => e.status == EventStatus.rejected)
        .toList()
      ..sort(
        (a, b) =>
            (b.updatedAt ?? b.createdAt).compareTo(a.updatedAt ?? a.createdAt),
      );
    final drafts = filtered.where((e) => e.status == EventStatus.draft).toList()
      ..sort(
        (a, b) =>
            (b.updatedAt ?? b.createdAt).compareTo(a.updatedAt ?? a.createdAt),
      );

    if (accepted.isEmpty &&
        underReview.isEmpty &&
        needsChanges.isEmpty &&
        drafts.isEmpty) {
      return _EmptyState(
        icon: Icons.event_note_outlined,
        title: searchQuery.isNotEmpty || typeFilter != null
            ? 'No events match your filters'
            : 'No events yet',
        subtitle: searchQuery.isEmpty && typeFilter == null
            ? canCreate
                  ? 'Tap "+ Create Event" to schedule your first event.'
                  : 'No events have been organised yet.'
            : null,
      );
    }

    final items = <Widget>[];

    void addSection(String label, Color color, List<EventModel> sectionEvents) {
      if (sectionEvents.isEmpty) return;
      items.add(_SectionHeader(label: label, color: color));
      for (int i = 0; i < sectionEvents.length; i++) {
        items.add(_EventManagementCard(event: sectionEvents[i]));
        if (i < sectionEvents.length - 1) {
          items.add(const Divider(height: 1, color: AppColors.grey));
        }
      }
      items.add(const SizedBox(height: 20));
    }

    addSection('Accepted', AppColors.success, accepted);
    addSection('Under Review', AppColors.warning, underReview);
    addSection('Needs Changes', AppColors.danger, needsChanges);
    addSection('Drafts', AppColors.greyDark, drafts);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: items,
    );
  }
}

// ─────────────────────────────────────────
// Section header (colored left bar)
// ─────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 2),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Event card (flat, no elevation)
// ─────────────────────────────────────────

class _EventManagementCard extends StatelessWidget {
  const _EventManagementCard({required this.event});

  final EventModel event;

  ({String label, Color color})? get _badge {
    if (event.isDelayResubmission) {
      return (label: 'Delayed', color: AppColors.warning);
    }
    return switch (event.status) {
      EventStatus.approved || EventStatus.published =>
        event.isEffectivelyDelayed
            ? (label: 'Delayed', color: AppColors.warning)
            : (label: 'On Time', color: AppColors.success),
      EventStatus.delayed => (label: 'Delayed', color: AppColors.warning),
      EventStatus.cancelled => (label: 'Cancelled', color: AppColors.danger),
      EventStatus.rejected => (label: 'Rejected', color: AppColors.danger),
      EventStatus.completed => (label: 'Completed', color: AppColors.brandDark),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = _badge;

    return InkWell(
      onTap: () => context.pushNamed(
        RouteNames.eventDetail,
        pathParameters: {'id': event.id},
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left: title + date + description
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (event.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      event.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Right: operational status badge
            if (badge != null) ...[
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  badge.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: badge.color,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, this.subtitle});

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 56, color: AppColors.grey),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
