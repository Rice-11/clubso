/// Static preview of [MyEventsScreen] — 5-tab event list with status chips.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewMyEvents extends StatelessWidget {
  const PreviewMyEvents({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          title: const Text('My Events'),
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.black,
          elevation: 0,
          scrolledUnderElevation: 0,
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppColors.brand,
            labelColor: AppColors.brand,
            unselectedLabelColor: AppColors.greyDark,
            dividerColor: AppColors.grey,
            tabs: const [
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
            // Upcoming
            _EventList(events: const [
              _EventData('15', 'MAR', 'Annual Hackathon 2025', 'Tech Society', 'upcoming'),
              _EventData('17', 'MAR', 'Photography Workshop', 'Photography Club', 'upcoming'),
            ]),
            // Waitlisted
            _EventList(events: const [
              _EventData('20', 'MAR', 'Debate Training', 'Debate Society', 'waitlisted'),
            ]),
            // Ongoing
            _EventList(events: const [
              _EventData('21', 'MAR', 'Welcome Week Social', 'Student Council', 'ongoing'),
            ]),
            // Past
            _EventList(events: const [
              _EventData('10', 'MAR', 'UI/UX Workshop', 'Tech Society', 'past'),
              _EventData('08', 'MAR', 'Photo Walk', 'Photography Club', 'past'),
            ]),
            // Cancelled
            const _EmptyState(),
          ],
        ),
      ),
    );
  }
}

class _EventData {
  const _EventData(this.day, this.month, this.title, this.club, this.status);
  final String day;
  final String month;
  final String title;
  final String club;
  final String status;
}

class _EventList extends StatelessWidget {
  const _EventList({required this.events});
  final List<_EventData> events;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 20),
      itemCount: events.length,
      itemBuilder: (_, i) => _EventCard(event: events[i]),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});
  final _EventData event;

  Color get _dateBg {
    switch (event.status) {
      case 'past':
        return AppColors.grey.withValues(alpha: 0.3);
      case 'cancelled':
        return AppColors.danger.withValues(alpha: 0.08);
      default:
        return AppColors.brand.withValues(alpha: 0.12);
    }
  }

  (String label, Color bg, Color fg) get _statusChip {
    switch (event.status) {
      case 'upcoming':
        return ('Registered', AppColors.brand.withValues(alpha: 0.1), AppColors.brand);
      case 'waitlisted':
        return ('Waitlisted · #2', AppColors.warning.withValues(alpha: 0.1), AppColors.warning);
      case 'ongoing':
        return ('Ongoing · Check In', AppColors.info.withValues(alpha: 0.1), AppColors.info);
      case 'past':
        return ('Attended ✓', AppColors.success.withValues(alpha: 0.1), AppColors.success);
      case 'cancelled':
        return ('Cancelled', AppColors.danger.withValues(alpha: 0.1), AppColors.danger);
      default:
        return ('—', AppColors.grey, AppColors.greyDark);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chip = _statusChip;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: AppColors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: _dateBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(event.day,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.black,
                          height: 1)),
                  Text(event.month,
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.greyDark)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.group_outlined,
                          size: 14, color: AppColors.greyDark),
                      const SizedBox(width: 4),
                      Text(event.club,
                          style: TextStyle(
                              fontSize: 12, color: AppColors.greyDark)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: chip.$2,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(chip.$1,
                        style: TextStyle(
                            fontSize: 11,
                            color: chip.$3,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: AppColors.grey.withValues(alpha: 0.5), size: 18),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: AppColors.grey),
          const SizedBox(height: 12),
          Text('No cancelled events',
              style: TextStyle(
                  fontSize: 16, color: AppColors.greyDark)),
        ],
      ),
    );
  }
}
