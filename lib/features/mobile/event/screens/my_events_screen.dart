library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_segmented_control.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Main screen — Upcoming | Ongoing | Waitlisted
// ─────────────────────────────────────────────────────────────────────────────

enum _Segment { upcoming, ongoing, waitlisted }

class MyEventsScreen extends ConsumerStatefulWidget {
  const MyEventsScreen({super.key});

  @override
  ConsumerState<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends ConsumerState<MyEventsScreen> {
  _Segment _segment = _Segment.upcoming;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _Segment.values.indexOf(_segment));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<EventRegistrationModel> _filtered(List<EventRegistrationModel> regs, _Segment seg) =>
      switch (seg) {
        _Segment.upcoming => regs.where((r) {
            if (r.status != RegistrationStatus.registered) return false;
            if (r.eventStatus == EventStatus.cancelled) return false;
            return r.isEventUpcoming;
          }).toList(),
        _Segment.ongoing => regs.where((r) {
            if (r.status == RegistrationStatus.cancelled) return false;
            if (r.eventStatus == EventStatus.cancelled) return false;
            return r.isEventOngoing;
          }).toList(),
        _Segment.waitlisted => regs.where((r) {
            if (r.status != RegistrationStatus.waitlisted) return false;
            if (r.eventStatus == EventStatus.cancelled) return false;
            return r.isEventUpcoming;
          }).toList(),
      };

  (String label, IconData icon) _emptyFor(_Segment seg) => switch (seg) {
        _Segment.upcoming => ('No upcoming events', Icons.event_available),
        _Segment.ongoing => ('No events happening right now', Icons.play_circle_outline),
        _Segment.waitlisted => ('Not on any waitlists', Icons.hourglass_top_outlined),
      };

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Events')),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
      );
    }

    final registrationsAsync = ref.watch(myEventsProvider(profile.profileId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Events'),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    _EventHistoryScreen(profileId: profile.profileId),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: AppSegmentedControl<_Segment>(
              segments: const {
                _Segment.upcoming: 'Upcoming',
                _Segment.ongoing: 'Ongoing',
                _Segment.waitlisted: 'Waitlisted',
              },
              selectedValue: _segment,
              onChanged: (v) {
                setState(() => _segment = v);
                _pageController.animateToPage(
                  _Segment.values.indexOf(v),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ),
          Expanded(
            child: registrationsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Failed to load events',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              data: (regs) => PageView(
                controller: _pageController,
                onPageChanged: (index) =>
                    setState(() => _segment = _Segment.values[index]),
                children: _Segment.values.map((seg) {
                  final filtered = _filtered(regs, seg);
                  if (filtered.isEmpty) {
                    final (label, icon) = _emptyFor(seg);
                    return _EmptyState(label: label, icon: icon);
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) =>
                        _RegistrationCard(registration: filtered[i]),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// History screen — Past | Cancelled
// ─────────────────────────────────────────────────────────────────────────────

enum _HistSegment { past, cancelled }

class _EventHistoryScreen extends ConsumerStatefulWidget {
  const _EventHistoryScreen({required this.profileId});

  final String profileId;

  @override
  ConsumerState<_EventHistoryScreen> createState() =>
      _EventHistoryScreenState();
}

class _EventHistoryScreenState extends ConsumerState<_EventHistoryScreen> {
  _HistSegment _segment = _HistSegment.past;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _HistSegment.values.indexOf(_segment));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<EventRegistrationModel> _filtered(List<EventRegistrationModel> regs, _HistSegment seg) =>
      switch (seg) {
        _HistSegment.past => regs.where((r) {
            if (r.status != RegistrationStatus.attended &&
                r.status != RegistrationStatus.missing) {
              return false;
            }
            final endTime = r.eventEndTime;
            if (endTime == null) return true;
            return DateTime.now().isAfter(endTime) ||
                r.eventStatus == EventStatus.completed ||
                r.eventStatus == EventStatus.cancelled;
          }).toList(),
        _HistSegment.cancelled => regs.where((r) {
            return r.status == RegistrationStatus.cancelled ||
                r.eventStatus == EventStatus.cancelled;
          }).toList(),
      };

  (String label, IconData icon) _emptyFor(_HistSegment seg) => switch (seg) {
        _HistSegment.past => ('No past events yet', Icons.history_rounded),
        _HistSegment.cancelled => ('No cancelled events', Icons.event_busy),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final registrationsAsync = ref.watch(myEventsProvider(widget.profileId));

    return Scaffold(
      appBar: AppBar(title: const Text('Event History')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: AppSegmentedControl<_HistSegment>(
              segments: const {
                _HistSegment.past: 'Past',
                _HistSegment.cancelled: 'Cancelled',
              },
              selectedValue: _segment,
              onChanged: (v) {
                setState(() => _segment = v);
                _pageController.animateToPage(
                  _HistSegment.values.indexOf(v),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ),
          Expanded(
            child: registrationsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Failed to load history',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              data: (regs) => PageView(
                controller: _pageController,
                onPageChanged: (index) =>
                    setState(() => _segment = _HistSegment.values[index]),
                children: _HistSegment.values.map((seg) {
                  final filtered = _filtered(regs, seg);
                  if (filtered.isEmpty) {
                    final (label, icon) = _emptyFor(seg);
                    return _EmptyState(label: label, icon: icon);
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) =>
                        _RegistrationCard(registration: filtered[i]),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Registration card
// ─────────────────────────────────────────────────────────────────────────────

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({required this.registration});

  final EventRegistrationModel registration;

  Color get _statusColor {
    if (registration.eventStatus == EventStatus.cancelled) {
      return AppColors.greyDark;
    }
    if (registration.isEventOngoing) return AppColors.info;

    return switch (registration.status) {
      RegistrationStatus.attended => AppColors.brand,
      RegistrationStatus.waitlisted => AppColors.warning,
      RegistrationStatus.cancelled => AppColors.greyDark,
      RegistrationStatus.missing => AppColors.danger,
      RegistrationStatus.registered => AppColors.success,
    };
  }

  String get _statusLabel {
    if (registration.eventStatus == EventStatus.cancelled) return 'Event Cancelled';
    if (registration.isEventOngoing) return 'Happening Now';
    if (registration.eventStatus == EventStatus.delayed &&
        registration.isEventUpcoming) {
      return 'Delayed';
    }
    return registration.status.displayLabel;
  }

  IconData get _leadingIcon {
    if (registration.eventType == 'volunteer') return Icons.volunteer_activism;
    if (registration.isEventOngoing) return Icons.play_circle_outline;
    return switch (registration.status) {
      RegistrationStatus.attended => Icons.check_circle_outline,
      RegistrationStatus.missing => Icons.cancel_outlined,
      _ => Icons.event,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _statusColor;

    String? location;
    if (registration.eventIsOnline == true) {
      location = 'Online';
    } else if (registration.eventVenueName != null) {
      location = registration.eventVenueName;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.pushNamed(
          RouteNames.eventDetail,
          pathParameters: {'id': registration.eventId},
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Icon container
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_leadingIcon, color: color),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      registration.eventTitle ?? 'Event',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (registration.clubName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        registration.clubName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    if (registration.eventStartTime != null)
                      Row(
                        children: [
                          const Icon(Icons.access_time,
                              size: 12, color: AppColors.greyDark),
                          const SizedBox(width: 3),
                          Text(
                            DateFormat('E, d MMM · HH:mm').format(
                              registration.eventStartTime!.toLocal(),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.greyDark,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    if (location != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            registration.eventIsOnline == true
                                ? Icons.videocam_outlined
                                : Icons.location_on_outlined,
                            size: 12,
                            color: AppColors.greyDark,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.greyDark,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _statusLabel,
                        style: TextStyle(
                          fontSize: 10,
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
