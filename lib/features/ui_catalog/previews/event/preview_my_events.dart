/// Static preview of [MyEventsScreen] — 5-tab event list with status chips.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

const _kEventName = 'Annual Hackathon 2025';
const _kEventDate = 'Sat, 15 Mar 2025 · 9:00 AM';
const _kEventVenue = 'MPH Block A, Level 2';
const _kClubName = 'Computer Science Society';

// ─────────────────────────────────────────
// Mock data model
// ─────────────────────────────────────────

class _MockRegistration {
  const _MockRegistration({
    required this.eventTitle,
    required this.clubName,
    required this.date,
    required this.venue,
    required this.statusLabel,
    required this.statusColor,
    required this.icon,
    this.isVolunteer = false,
  });

  final String eventTitle;
  final String clubName;
  final String date;
  final String venue;
  final String statusLabel;
  final Color statusColor;
  final IconData icon;
  final bool isVolunteer;
}

const _upcoming = [
  _MockRegistration(
    eventTitle: _kEventName,
    clubName: _kClubName,
    date: _kEventDate,
    venue: _kEventVenue,
    statusLabel: 'Registered',
    statusColor: AppColors.success,
    icon: Icons.event,
  ),
  _MockRegistration(
    eventTitle: 'Tech Talk: Flutter & Dart',
    clubName: _kClubName,
    date: 'Mon, 24 Mar 2025 · 3:00 PM',
    venue: 'Auditorium Block B',
    statusLabel: 'Registered',
    statusColor: AppColors.success,
    icon: Icons.event,
  ),
];

const _waitlisted = [
  _MockRegistration(
    eventTitle: 'Web Dev Workshop',
    clubName: 'Web Development Society',
    date: 'Fri, 28 Mar 2025 · 10:00 AM',
    venue: 'Lab 201, Block C',
    statusLabel: 'Waitlisted',
    statusColor: AppColors.warning,
    icon: Icons.event,
  ),
];

const _past = [
  _MockRegistration(
    eventTitle: 'CS Society Orientation Night',
    clubName: _kClubName,
    date: 'Sat, 1 Feb 2025 · 7:00 PM',
    venue: 'MPH Block A',
    statusLabel: 'Attended',
    statusColor: AppColors.brand,
    icon: Icons.check_circle_outline,
  ),
  _MockRegistration(
    eventTitle: 'Campus Cleanup Drive',
    clubName: 'Green Earth Club',
    date: 'Sun, 9 Feb 2025 · 8:00 AM',
    venue: 'Main Campus Grounds',
    statusLabel: 'Attended',
    statusColor: AppColors.brand,
    icon: Icons.volunteer_activism,
    isVolunteer: true,
  ),
];

const _cancelled = [
  _MockRegistration(
    eventTitle: 'Python Bootcamp',
    clubName: _kClubName,
    date: 'Sat, 22 Feb 2025 · 9:00 AM',
    venue: 'Lab 302, Block C',
    statusLabel: 'Event Cancelled',
    statusColor: AppColors.greyDark,
    icon: Icons.event_busy,
  ),
];

// ─────────────────────────────────────────
// Screen
// ─────────────────────────────────────────

class PreviewMyEvents extends StatelessWidget {
  const PreviewMyEvents({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Events'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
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
        body: TabBarView(
          children: [
            _EventList(regs: _upcoming, emptyIcon: Icons.event_available, emptyMessage: 'No upcoming events'),
            _EventList(regs: _waitlisted, emptyIcon: Icons.hourglass_top_outlined, emptyMessage: 'Not on any waitlists'),
            _EventList(regs: const [], emptyIcon: Icons.play_circle_outline, emptyMessage: 'No events happening right now'),
            _EventList(regs: _past, emptyIcon: Icons.history, emptyMessage: 'No past events yet'),
            _EventList(regs: _cancelled, emptyIcon: Icons.event_busy, emptyMessage: 'No cancelled events'),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Tab list
// ─────────────────────────────────────────

class _EventList extends StatelessWidget {
  const _EventList({
    required this.regs,
    required this.emptyIcon,
    required this.emptyMessage,
  });

  final List<_MockRegistration> regs;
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
              style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.greyDark),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: regs.length,
      itemBuilder: (_, i) => _RegistrationCard(reg: regs[i]),
    );
  }
}

// ─────────────────────────────────────────
// Registration card
// ─────────────────────────────────────────

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({required this.reg});

  final _MockRegistration reg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = reg.statusColor;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(reg.icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reg.eventTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reg.clubName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.greyDark),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 12, color: AppColors.greyDark),
                        const SizedBox(width: 3),
                        Text(
                          reg.date,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 12, color: AppColors.greyDark),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            reg.venue,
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
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        reg.statusLabel,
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
