library;

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../event/models/event_model.dart';

class CreateEventCard extends ConsumerWidget {
  const CreateEventCard({
    super.key,
    required this.clubId,
    required this.eventJson,
  });

  final String clubId;
  final String eventJson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    Map<String, dynamic> data = {};
    try {
      data = jsonDecode(eventJson) as Map<String, dynamic>;
    } catch (_) {
      // Hide the card if the AI returned invalid JSON.
      return const SizedBox.shrink();
    }

    final title = data['title'] as String? ?? 'New Event';
    final description = data['description'] as String? ?? '';
    final capacity = (data['capacity'] as num?)?.toInt() ?? 50;
    final venueId = data['venueId'] as String?;
    final venueName = data['venueName'] as String?;

    bool isOnline = false;
    final isOnlineRaw = data['isOnline'];
    if (isOnlineRaw is bool) {
      isOnline = isOnlineRaw;
    } else if (isOnlineRaw is String) {
      isOnline = isOnlineRaw.toLowerCase().trim() == 'true';
    }
    final looksOnline = (venueName ?? '').toLowerCase().trim();
    if (looksOnline == 'online' ||
        looksOnline == 'virtual' ||
        looksOnline == 'remote') {
      isOnline = true;
    }

    DateTime? startTime;
    if (data['startTime'] != null) {
      startTime = DateTime.tryParse(data['startTime'] as String);
    }
    DateTime? endTime;
    if (data['endTime'] != null) {
      endTime = DateTime.tryParse(data['endTime'] as String);
    }
    final agenda = data['agenda'] as String?;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            // Pre-fill the create-event form with a draft event using the AI's details.
            final templateEvent = EventModel(
              id: 'dummy',
              universityId: 'dummy',
              createdById: 'dummy',
              title: title,
              description: description,
              status: EventStatus.draft,
              eventType: EventType.event,
              startTime: startTime ?? DateTime.now(),
              endTime: endTime ?? DateTime.now().add(const Duration(hours: 2)),
              capacity: capacity,
              venueId: isOnline ? null : venueId,
              venueName: venueName,
              isOnline: isOnline,
              agenda: agenda,
              createdAt: DateTime.now(),
            );

            context.pushNamed(
              RouteNames.createEvent,
              queryParameters: {'clubId': clubId},
              extra: templateEvent,
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.brandLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.brand,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Autofill Event Details',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Title: $title',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: AppColors.greyDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
