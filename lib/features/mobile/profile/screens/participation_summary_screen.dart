library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../providers/profile_provider.dart';
import '../providers/participation_provider.dart';
import '../../event/models/event_registration_model.dart';

class ParticipationSummaryScreen extends ConsumerWidget {
  const ParticipationSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Portfolio')),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
      );
    }

    final summaryAsync = ref.watch(
      participationSummaryProvider(profile.profileId),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('My Portfolio')),
      body: summaryAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load portfolio',
            style: theme.textTheme.bodyLarge,
          ),
        ),
        data: (summary) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Stats row
              Row(
                children: [
                  _StatCard(
                    label: 'Events',
                    value: '${summary.eventsAttended}',
                    icon: Icons.event,
                    color: AppColors.brand,
                  ),
                  const SizedBox(width: 12),
                  _StatCard(
                    label: 'Vol. Hours',
                    value: '${summary.volunteerHours}h',
                    icon: Icons.volunteer_activism,
                    color: AppColors.info,
                  ),
                  const SizedBox(width: 12),
                  _StatCard(
                    label: 'Clubs',
                    value: '${summary.clubsJoined}',
                    icon: Icons.group,
                    color: AppColors.brandDark,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Badges section
              if (summary.badgesEarned.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Badges Earned',
                  count: summary.badgesEarned.length,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: summary.badgesEarned.map((eb) {
                    return Chip(
                      avatar: const Icon(
                        Icons.star,
                        size: 16,
                        color: AppColors.award,
                      ),
                      label: Text(
                        eb.badgeName ?? 'Badge',
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: AppColors.award.withValues(alpha: 0.1),
                      side: BorderSide.none,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
              ],

              // Event history
              if (summary.registrations.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Event History',
                  count: summary.registrations.length,
                ),
                const SizedBox(height: 8),
                ...summary.registrations.map(
                  (reg) => _EventHistoryTile(registration: reg),
                ),
              ] else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.event_busy,
                          size: 48,
                          color: AppColors.grey,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No events attended yet',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.brand.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.brandDark,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _EventHistoryTile extends StatelessWidget {
  const _EventHistoryTile({required this.registration});

  final EventRegistrationModel registration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVolunteer = registration.eventType == 'volunteer';
    final date = registration.checkedInAt ?? registration.registeredAt;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (isVolunteer ? AppColors.info : AppColors.brand)
              .withValues(alpha: 0.15),
          child: Icon(
            isVolunteer ? Icons.volunteer_activism : Icons.event,
            color: isVolunteer ? AppColors.info : AppColors.brand,
            size: 18,
          ),
        ),
        title: Text(
          registration.eventTitle ?? 'Event',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          DateFormat('d MMM yyyy').format(date.toLocal()),
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
        ),
        trailing: isVolunteer
            ? Chip(
                label: const Text(
                  '+2h',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.info,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                side: BorderSide.none,
                padding: EdgeInsets.zero,
              )
            : null,
      ),
    );
  }
}
