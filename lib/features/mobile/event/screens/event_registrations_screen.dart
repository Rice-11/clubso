library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../models/event_registration_model.dart';
import '../providers/providers.dart';

class EventRegistrationsScreen extends ConsumerWidget {
  const EventRegistrationsScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final regsAsync = ref.watch(eventRegistrationsProvider(eventId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Registrations')),
      body: regsAsync.when(
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.brand)),
        error: (e, _) => Center(
          child: Text('Failed to load registrations',
              style: theme.textTheme.bodyLarge),
        ),
        data: (regs) {
          final registered = regs
              .where((r) => r.status == RegistrationStatus.registered)
              .toList();
          final waitlisted = regs
              .where((r) => r.status == RegistrationStatus.waitlisted)
              .toList();
          final attended = regs
              .where((r) => r.status == RegistrationStatus.attended)
              .toList();

          return ListView(
            children: [
              if (registered.isNotEmpty) ...[
                _SectionHeader(
                    title: 'Registered', count: registered.length),
                ...registered.map((r) => _RegTile(reg: r)),
              ],
              if (attended.isNotEmpty) ...[
                _SectionHeader(title: 'Attended', count: attended.length),
                ...attended.map((r) => _RegTile(reg: r)),
              ],
              if (waitlisted.isNotEmpty) ...[
                _SectionHeader(
                    title: 'Waitlist', count: waitlisted.length),
                ...waitlisted.map((r) => _RegTile(reg: r)),
              ],
            ],
          );
        },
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text('$title ($count)',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(
                  color: AppColors.greyDark,
                  fontWeight: FontWeight.bold)),
    );
  }
}

class _RegTile extends StatelessWidget {
  const _RegTile({required this.reg});

  final EventRegistrationModel reg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.brandLight,
        backgroundImage: reg.studentAvatarUrl != null
            ? CachedNetworkImageProvider(reg.studentAvatarUrl!)
            : null,
        child: reg.studentAvatarUrl == null
            ? Text(
                (reg.studentName?.isNotEmpty == true)
                    ? reg.studentName![0].toUpperCase()
                    : '?',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand,
                    fontSize: 12))
            : null,
      ),
      title: Text(reg.studentName ?? 'Student',
          style: theme.textTheme.bodyMedium),
      subtitle: Text(reg.studentId ?? reg.studentEmail ?? '',
          style:
              theme.textTheme.bodySmall?.copyWith(color: AppColors.greyDark)),
      trailing: reg.hasCheckedIn
          ? const Icon(Icons.check_circle, color: AppColors.success, size: 20)
          : null,
    );
  }
}
