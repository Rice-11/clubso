part of '../screens/event_detail_screen.dart';

class _CompleteEventButton extends ConsumerWidget {
  const _CompleteEventButton({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(eventActionProvider);
    return AppFilledButton(
      backgroundColor: AppColors.success,
      onPressed: state.isLoading
          ? null
          : () async {
              final ok = await ref
                  .read(eventActionProvider.notifier)
                  .complete(event.id, clubId: event.clubId ?? '');
              if (context.mounted) {
                if (ok) {
                  AppToast.showSuccess(context, 'Event marked as completed');
                } else {
                  final msg = ref.read(eventActionProvider).errorMessage;
                  if (msg != null) AppToast.showError(context, msg);
                }
              }
            },
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline),
          SizedBox(width: 8),
          Text('Complete'),
        ],
      ),
    );
  }
}

class _PublishEventButton extends ConsumerWidget {
  const _PublishEventButton({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(createEventProvider);
    return AppFilledButton(
      backgroundColor: AppColors.success,
      onPressed: state.isLoading
          ? null
          : () async {
              final ok = await ref
                  .read(createEventProvider.notifier)
                  .publishEvent(event.id);
              if (context.mounted) {
                if (ok) {
                  final timing = ref.read(createEventProvider).publishTiming;
                  if (timing != null &&
                      timing.shouldWarn &&
                      !timing.shouldBlock) {
                    AppToast.showInfo(
                      context,
                      'Warning: this event starts in less than ${AppConstants.publishWarnBeforeDays} days.',
                    );
                  }
                  AppToast.showSuccess(
                    context,
                    'Event published! Students can now see and register.',
                  );
                } else {
                  AppToast.showError(context, 'Failed to publish event');
                }
              }
            },
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.public),
          SizedBox(width: 8),
          Text('Publish Event'),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    if (event.status == EventStatus.published ||
        event.status == EventStatus.delayed) {
      switch (event.runtimePhase) {
        case EventRuntimePhase.finished:
          color = AppColors.greyDark;
          label = 'Finished';
        case EventRuntimePhase.ongoing:
          color = AppColors.info;
          label = 'Ongoing';
        case EventRuntimePhase.onSchedule:
          if (event.status == EventStatus.delayed) {
            color = AppColors.warning;
            label = 'Delayed';
          } else {
            color = AppColors.success;
            label = 'On Schedule';
          }
      }
    } else {
      switch (event.status) {
        case EventStatus.cancelled:
          color = AppColors.danger;
          label = 'Cancelled';
        case EventStatus.completed:
          color = AppColors.brand;
          label = 'Completed';
        default:
          color = AppColors.greyDark;
          label = event.status.displayLabel;
      }
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.5)),
      ),
      child: const Text(
        'Volunteer',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.info,
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.grey,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.greyDark,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.greyDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.greyDark),
          ),
        ),
      ],
    );
  }
}

class _RegistrationDeadlineRow extends StatelessWidget {
  const _RegistrationDeadlineRow({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final deadline = event.effectiveDeadline;
    final isOpen = event.isRegistrationOpen;
    final isDefault = event.registrationDeadline == null;

    // Hide the deadline row once the default start-time cutoff has passed.
    if (!isOpen && isDefault) return const SizedBox.shrink();

    final formatted = DateFormat('E, d MMM · HH:mm').format(deadline.toLocal());
    final label = isOpen
        ? 'Registration closes $formatted'
        : 'Registration closed ${DateFormat('d MMM').format(deadline.toLocal())}';
    final color = isOpen ? AppColors.greyDark : AppColors.danger;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lock_clock_outlined, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontStyle: isOpen ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ),
      ],
    );
  }
}

class _MomentsRow extends ConsumerWidget {
  const _MomentsRow({
    required this.event,
    required this.profileId,
    required this.isLeader,
    required this.isAttended,
  });

  final EventModel event;
  final String profileId;
  final bool isLeader;
  final bool isAttended;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isAttended && !isLeader) return const SizedBox.shrink();

    final bucketAsync = ref.watch(momentBucketProvider(event.id));
    final photoCount = bucketAsync.asData?.value?.photos.length ?? 0;

    return InkWell(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(12),
        bottomRight: Radius.circular(12),
      ),
      onTap: () => context.pushNamed(
        RouteNames.momentBucket,
        pathParameters: {'id': event.id},
        queryParameters: {'title': event.title},
        extra: {
          'isLeader': isLeader,
          'isAttended': isAttended,
          'eventStartTime': event.effectiveStartTime.toIso8601String(),
          'eventEndTime': event.effectiveEndTime.toIso8601String(),
        },
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.brand,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Event Moments',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            if (photoCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$photoCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: AppColors.greyDark),
          ],
        ),
      ),
    );
  }
}

class _OrganizerRow extends StatelessWidget {
  const _OrganizerRow({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(10),
            image: event.clubLogoUrl != null
                ? DecorationImage(
                    image: CachedNetworkImageProvider(event.clubLogoUrl!),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: event.clubLogoUrl == null
              ? const Icon(
                  Icons.groups_rounded,
                  color: AppColors.brand,
                  size: 22,
                )
              : null,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Organiser',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            Text(
              event.clubName!,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EventStatusBanner extends StatelessWidget {
  const _EventStatusBanner({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    final Widget? trailing;

    switch (event.status) {
      case EventStatus.delayed:
        if (event.runtimePhase == EventRuntimePhase.finished) {
          color = AppColors.greyDark;
          label = 'Finished';
          trailing = null;
        } else if (event.runtimePhase == EventRuntimePhase.ongoing) {
          color = AppColors.info;
          label = 'Ongoing';
          trailing = null;
        } else {
          color = AppColors.warning;
          label = 'Delayed';
          final mins = event.delayMinutes ?? 0;
          final String durationText;
          if (mins >= 1440) {
            final days = (mins / 1440).floor();
            durationText = '$days ${days == 1 ? 'Day' : 'Days'}';
          } else if (mins >= 60) {
            final hours = (mins / 60).floor();
            durationText = '$hours ${hours == 1 ? 'Hour' : 'Hours'}';
          } else {
            durationText = '$mins Min';
          }
          trailing = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.schedule, color: color, size: 15),
              const SizedBox(width: 4),
              Text(
                durationText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          );
        }
      case EventStatus.cancelled:
        color = AppColors.danger;
        label = 'Cancelled';
        trailing = null;
      case EventStatus.published:
        switch (event.runtimePhase) {
          case EventRuntimePhase.finished:
            color = AppColors.greyDark;
            label = 'Finished';
          case EventRuntimePhase.ongoing:
            color = AppColors.info;
            label = 'Ongoing';
          case EventRuntimePhase.onSchedule:
            color = AppColors.success;
            label = 'On Schedule';
        }
        trailing = null;
      default:
        color = AppColors.greyDark;
        label = event.status.displayLabel;
        trailing = null;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.2),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (trailing != null) ...[const Spacer(), trailing],
        ],
      ),
    );
  }
}

class _SeatsCard extends StatelessWidget {
  const _SeatsCard({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final seatsLeft = event.availableSpots;
    final waitlisted = event.waitlistSize;
    final seatsColor = seatsLeft == 0 ? AppColors.danger : AppColors.success;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Seats Left',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.greyDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      event.isFull ? '0' : '$seatsLeft',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: seatsColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: AppColors.grey),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Waitlisted',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.greyDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$waitlisted',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: waitlisted > 0
                            ? AppColors.warning
                            : AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value}) : valueColor = null;

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.brandLight.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: valueColor ?? theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DisputeCheckInTile extends ConsumerStatefulWidget {
  const _DisputeCheckInTile({
    required this.registrationId,
    required this.eventId,
    required this.profileId,
  });

  final String registrationId;
  final String eventId;
  final String profileId;

  @override
  ConsumerState<_DisputeCheckInTile> createState() =>
      _DisputeCheckInTileState();
}

class _DisputeCheckInTileState extends ConsumerState<_DisputeCheckInTile> {
  bool _isSubmitting = false;

  Future<void> _showDisputeSheet() async {
    final reasonController = TextEditingController();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.flag_outlined,
                    color: AppColors.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Report incorrect check-in',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Were you checked in without actually attending? '
              'Your report will be sent to the club leaders for review.',
              style: Theme.of(
                ctx,
              ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: 'Briefly describe what happened (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size.fromHeight(46),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.warning,
                      foregroundColor: AppColors.black,
                      shape: const StadiumBorder(),
                      minimumSize: const Size.fromHeight(46),
                    ),
                    child: const Text('Submit Report'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await EventRepository.instance.disputeCheckIn(
        registrationId: widget.registrationId,
        reason: reasonController.text.trim(),
      );
      ref.invalidate(
        myRegistrationProvider((
          eventId: widget.eventId,
          profileId: widget.profileId,
        )),
      );
      if (mounted) {
        AppToast.showSuccess(
          context,
          'Report submitted. Leaders will review your check-in.',
        );
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed to submit report.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isSubmitting ? null : _showDisputeSheet,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.flag_outlined, size: 15, color: AppColors.warning),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _isSubmitting
                    ? 'Submitting…'
                    : 'I didn\'t attend this event — report incorrect check-in',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (!_isSubmitting)
              const Icon(
                Icons.chevron_right,
                size: 16,
                color: AppColors.warning,
              ),
          ],
        ),
      ),
    );
  }
}

class _DisputedBanner extends StatelessWidget {
  const _DisputedBanner({this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.flag, size: 15, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Check-in dispute filed — under review',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (reason != null && reason!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    reason!,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.warning.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MissedEventBanner extends StatelessWidget {
  const _MissedEventBanner({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cancel_outlined, color: AppColors.danger, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'You missed this event. Check-in was not recorded.',
              style: TextStyle(fontSize: 13, color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
