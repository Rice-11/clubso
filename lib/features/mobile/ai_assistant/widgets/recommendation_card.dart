library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';

/// A compact card shown in the chat when the AI recommends a club.
/// The club ID and name are parsed from the [CLUB:id:name] marker in
/// the AI response text.
class RecommendationCard extends StatelessWidget {
  const RecommendationCard({
    super.key,
    required this.clubId,
    required this.clubName,
  });

  final String clubId;
  final String clubName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: AppColors.brandLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.4)),
      ),
      child: ListTile(
        dense: true,
        leading: const CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.brand,
          child: Icon(Icons.group, size: 16, color: AppColors.black),
        ),
        title: Text(
          clubName,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: const Text(
          'Recommended club',
          style: TextStyle(fontSize: 11, color: AppColors.greyDark),
        ),
        trailing: TextButton(
          onPressed: () => context.pushNamed(
            RouteNames.clubDetail,
            pathParameters: {'id': clubId},
          ),
          style: TextButton.styleFrom(foregroundColor: AppColors.brandDark),
          child: const Text('View'),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
    );
  }
}

/// A compact card shown in the chat when the AI recommends an event.
/// The event ID and title are parsed from the [EVENT:id:name] marker in
/// the AI response text. [startTime] and [clubName] are looked up from the
/// cached event catalog and shown as the subtitle.
class EventRecommendationCard extends StatelessWidget {
  const EventRecommendationCard({
    super.key,
    required this.eventId,
    required this.eventName,
    this.startTime,
    this.clubName,
  });

  final String eventId;
  final String eventName;
  final DateTime? startTime;
  final String? clubName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final parts = <String>[];
    if (startTime != null) {
      parts.add(DateFormat('EEE, MMM d · h:mm a').format(startTime!));
    }
    if (clubName != null) parts.add(clubName!);
    final subtitle = parts.isNotEmpty ? parts.join(' · ') : 'Upcoming event';

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: AppColors.brandLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.4)),
      ),
      child: ListTile(
        dense: true,
        leading: const CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.brand,
          child: Icon(Icons.event, size: 16, color: AppColors.black),
        ),
        title: Text(
          eventName,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
        ),
        trailing: TextButton(
          onPressed: () => context.pushNamed(
            RouteNames.eventDetail,
            pathParameters: {'id': eventId},
          ),
          style: TextButton.styleFrom(foregroundColor: AppColors.brandDark),
          child: const Text('Register'),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
    );
  }
}
