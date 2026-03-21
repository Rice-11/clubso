library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

class MyEventsScreen extends ConsumerWidget {
  const MyEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Events'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppColors.brand,
            labelColor: AppColors.brand,
            unselectedLabelColor: AppColors.greyDark,
            tabs: [
              Tab(text: 'Upcoming'),
              Tab(text: 'Waitlisted'),
              Tab(text: 'Ongoing'),
              Tab(text: 'Past'),
              Tab(text: 'Cancelled'),
            ],
          ),
        ),
        body: registrationsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.brand),
          ),
          error: (e, _) => Center(
            child: Text(
              'Failed to load events',
              style: theme.textTheme.bodyLarge,
            ),
          ),
          data: (regs) {
            // Upcoming: confirmed seat (registered), event hasn't started yet
            final upcoming = regs.where((r) {
              if (r.status != RegistrationStatus.registered) return false;
              if (r.eventStatus == EventStatus.cancelled) return false;
              return r.isEventUpcoming;
            }).toList();

            // Waitlisted: in queue, event not yet started/cancelled
            final waitlisted = regs.where((r) {
              if (r.status != RegistrationStatus.waitlisted) return false;
              if (r.eventStatus == EventStatus.cancelled) return false;
              return r.isEventUpcoming;
            }).toList();

            // Ongoing: event currently running, registration not cancelled.
            // Includes attended users who are still physically at the event.
            final ongoing = regs.where((r) {
              if (r.status == RegistrationStatus.cancelled) return false;
              if (r.eventStatus == EventStatus.cancelled) return false;
              return r.isEventOngoing;
            }).toList();

            // Past: attended/missing AND the event has actually ended.
            // Do not move here while the event clock is still running.
            final past = regs.where((r) {
              if (r.status != RegistrationStatus.attended &&
                  r.status != RegistrationStatus.missing) {
                return false;
              }
              final endTime = r.eventEndTime;
              if (endTime == null) { return true; }
              return DateTime.now().isAfter(endTime) ||
                  r.eventStatus == EventStatus.completed ||
                  r.eventStatus == EventStatus.cancelled;
            }).toList();

            // Cancelled: cancelled registration OR event cancelled
            final cancelled = regs.where((r) {
              return r.status == RegistrationStatus.cancelled ||
                  r.eventStatus == EventStatus.cancelled;
            }).toList();

            return TabBarView(
              children: [
                _EventList(
                  regs: upcoming,
                  emptyIcon: Icons.event_available,
                  emptyMessage: 'No upcoming events',
                ),
                _EventList(
                  regs: waitlisted,
                  emptyIcon: Icons.hourglass_top_outlined,
                  emptyMessage: 'Not on any waitlists',
                ),
                _EventList(
                  regs: ongoing,
                  emptyIcon: Icons.play_circle_outline,
                  emptyMessage: 'No events happening right now',
                ),
                _EventList(
                  regs: past,
                  emptyIcon: Icons.history,
                  emptyMessage: 'No past events yet',
                ),
                _EventList(
                  regs: cancelled,
                  emptyIcon: Icons.event_busy,
                  emptyMessage: 'No cancelled events',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList({
    required this.regs,
    required this.emptyIcon,
    required this.emptyMessage,
  });

  final List<EventRegistrationModel> regs;
  final IconData emptyIcon;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (regs.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(emptyIcon, size: 64, color: AppColors.grey),
            const SizedBox(height: 12),
            Text(
              emptyMessage,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: regs.length,
      itemBuilder: (_, i) => _RegistrationCard(registration: regs[i]),
    );
  }
}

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

    // Location info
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
              // Icon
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
