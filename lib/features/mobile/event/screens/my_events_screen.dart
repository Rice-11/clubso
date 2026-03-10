library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('My Events')),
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
        data: (regs) => regs.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.event_busy,
                      size: 64,
                      color: AppColors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No events registered',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: regs.length,
                itemBuilder: (_, i) => _RegistrationCard(registration: regs[i]),
              ),
      ),
    );
  }
}

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({required this.registration});

  final EventRegistrationModel registration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = registration.status;
    final Color color;
    switch (status) {
      case RegistrationStatus.registered:
        color = AppColors.success;
      case RegistrationStatus.waitlisted:
        color = AppColors.warning;
      case RegistrationStatus.attended:
        color = AppColors.brand;
      case RegistrationStatus.cancelled:
        color = AppColors.greyDark;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            registration.eventType == 'volunteer'
                ? Icons.volunteer_activism
                : Icons.event,
            color: color,
          ),
        ),
        title: Text(
          registration.eventTitle ?? 'Event',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (registration.eventStartTime != null)
              Text(
                DateFormat(
                  'E, d MMM · HH:mm',
                ).format(registration.eventStartTime!.toLocal()),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                status.displayLabel,
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right, color: AppColors.grey),
        onTap: () => context.pushNamed(
          RouteNames.eventDetail,
          pathParameters: {'id': registration.eventId},
        ),
      ),
    );
  }
}
