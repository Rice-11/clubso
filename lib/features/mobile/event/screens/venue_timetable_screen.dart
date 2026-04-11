library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/theme.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/event_model.dart';
import '../providers/providers.dart';

class VenueTimetableScreen extends ConsumerStatefulWidget {
  const VenueTimetableScreen({super.key});

  @override
  ConsumerState<VenueTimetableScreen> createState() =>
      _VenueTimetableScreenState();
}

class _VenueTimetableScreenState extends ConsumerState<VenueTimetableScreen> {
  Future<void> _pickDate() async {
    final current = ref.read(venueTimetableDateProvider);
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: now.subtract(const Duration(days: 180)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    ref.read(venueTimetableDateProvider.notifier).setDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(venueTimetableDateProvider);
    final profile = ref.watch(profileProvider).profile;
    final universityId = profile?.universityId;

    if (universityId == null || universityId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Venue Timetable')),
        body: const Center(
          child: Text(
            'University profile is not ready. Please refresh and try again.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final occupiedAsync = ref.watch(
      occupiedVenueEventsProvider((
        universityId: universityId,
        date: selectedDate,
      )),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Venue Timetable')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: _DateWindowCard(
              selectedDate: selectedDate,
              onPickDate: _pickDate,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.brand,
              onRefresh: () async {
                ref.invalidate(
                  occupiedVenueEventsProvider((
                    universityId: universityId,
                    date: selectedDate,
                  )),
                );
              },
              child: occupiedAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                ),
                error: (e, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Center(child: Text('Failed to load venue timetable')),
                  ],
                ),
                data: (events) {
                  if (events.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 180),
                        Center(
                          child: Text(
                            'No occupied venues in 10:00–18:00 for this day.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  }

                  final grouped = <String, List<EventModel>>{};
                  for (final event in events) {
                    final venue = event.venueName ?? 'Unknown Venue';
                    grouped.putIfAbsent(venue, () => []).add(event);
                  }

                  final sections = grouped.entries.toList()
                    ..sort((a, b) => a.key.compareTo(b.key));

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: sections.length,
                    itemBuilder: (context, index) {
                      final section = sections[index];
                      final venueEvents = section.value
                        ..sort((a, b) => a.startTime.compareTo(b.startTime));
                      return _VenueSection(
                        venueName: section.key,
                        events: venueEvents,
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateWindowCard extends StatelessWidget {
  const _DateWindowCard({required this.selectedDate, required this.onPickDate});

  final DateTime selectedDate;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final label = DateFormat('EEE, d MMM yyyy').format(selectedDate);
    final theme = Theme.of(context);
    final window =
        '${AppConstants.roomBookingStartHour.toString().padLeft(2, '0')}:00'
        '–${AppConstants.roomBookingEndHour.toString().padLeft(2, '0')}:00';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Operating hours: $window',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onPickDate, child: const Text('Change')),
        ],
      ),
    );
  }
}

class _VenueSection extends StatelessWidget {
  const _VenueSection({required this.venueName, required this.events});

  final String venueName;
  final List<EventModel> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.meeting_room_outlined, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    venueName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${events.length} occupied',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...events.map((event) => _OccupiedEventTile(event: event)),
          ],
        ),
      ),
    );
  }
}

class _OccupiedEventTile extends StatelessWidget {
  const _OccupiedEventTile({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = DateFormat('HH:mm').format(event.startTime.toLocal());
    final end = DateFormat('HH:mm').format(event.endTime.toLocal());
    final clubLabel = event.clubName?.trim().isNotEmpty == true
        ? event.clubName!
        : 'University event';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.warning,
              borderRadius: BorderRadius.circular(2),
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
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$start–$end · $clubLabel',
                  style: theme.textTheme.bodySmall?.copyWith(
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
