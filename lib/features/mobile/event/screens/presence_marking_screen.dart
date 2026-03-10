library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/event_registration_model.dart';
import '../providers/providers.dart';
import '../repositories/event_repository.dart';

class PresenceMarkingScreen extends ConsumerStatefulWidget {
  const PresenceMarkingScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<PresenceMarkingScreen> createState() =>
      _PresenceMarkingScreenState();
}

class _PresenceMarkingScreenState extends ConsumerState<PresenceMarkingScreen> {
  final Set<String> _markedIds = {};
  bool _isSaving = false;

  Future<void> _mark(String registrationId) async {
    setState(() {
      _markedIds.add(registrationId);
      _isSaving = true;
    });
    try {
      await EventRepository.instance.markPresence(
        registrationId: registrationId,
      );
    } catch (_) {
      setState(() => _markedIds.remove(registrationId));
      if (mounted) {
        AppToast.showError(context, 'Failed to mark presence');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final regsAsync = ref.watch(eventRegistrationsProvider(widget.eventId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mark Attendance'),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: AppColors.brand,
                  strokeWidth: 2,
                ),
              ),
            ),
        ],
      ),
      body: regsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load registrations',
            style: theme.textTheme.bodyLarge,
          ),
        ),
        data: (regs) {
          final eligible = regs
              .where(
                (r) =>
                    r.status == RegistrationStatus.registered ||
                    r.status == RegistrationStatus.attended,
              )
              .toList();

          if (eligible.isEmpty) {
            return const Center(
              child: Text(
                'No registrations to mark',
                style: TextStyle(color: AppColors.greyDark),
              ),
            );
          }

          return ListView.builder(
            itemCount: eligible.length,
            itemBuilder: (_, i) {
              final reg = eligible[i];
              final isMarked = reg.hasCheckedIn || _markedIds.contains(reg.id);

              return ListTile(
                leading: CircleAvatar(
                  radius: 20,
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
                          ),
                        )
                      : null,
                ),
                title: Text(
                  reg.studentName ?? 'Student',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  reg.studentId ?? reg.studentEmail ?? '',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                trailing: isMarked
                    ? const Icon(Icons.check_circle, color: AppColors.success)
                    : FilledButton(
                        onPressed: () => _mark(reg.id),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.brand,
                          foregroundColor: AppColors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Mark',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
