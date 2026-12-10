part of '../screens/event_detail_screen.dart';

class _WaitlistTile extends ConsumerWidget {
  const _WaitlistTile({
    required this.eventId,
    required this.waitlistSize,
    this.myReg,
  });

  final String eventId;
  final int waitlistSize;
  final EventRegistrationModel? myReg;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWaitlisted = myReg?.status == RegistrationStatus.waitlisted;
    final myPosition = myReg?.waitlistPosition;

    final label = isWaitlisted && myPosition != null
        ? 'You\'re #$myPosition in the waitlist — tap to view'
        : 'Waitlist · $waitlistSize ${waitlistSize == 1 ? 'person' : 'people'} — tap to view';

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) =>
            _WaitlistSheet(eventId: eventId, myProfileId: myReg?.profileId),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.people_outline,
              size: 16,
              color: AppColors.warning,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, size: 16, color: AppColors.warning),
          ],
        ),
      ),
    );
  }
}

class _WaitlistSheet extends ConsumerWidget {
  const _WaitlistSheet({required this.eventId, this.myProfileId});

  final String eventId;
  final String? myProfileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waitlistAsync = ref.watch(eventWaitlistProvider(eventId));

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                const Icon(Icons.people_outline, color: AppColors.warning),
                const SizedBox(width: 8),
                Text(
                  'Waitlist',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 24),
          waitlistAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            ),
            error: (_, e) => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Failed to load waitlist')),
            ),
            data: (list) {
              if (list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32, horizontal: 24),
                  child: Center(child: Text('No one on the waitlist.')),
                );
              }
              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.45,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: list.length,
                  itemBuilder: (ctx, i) {
                    final entry = list[i];
                    final isMe = entry.profileId == myProfileId;
                    final position = entry.waitlistPosition ?? i + 1;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isMe
                            ? AppColors.brand.withValues(alpha: 0.2)
                            : AppColors.warning.withValues(alpha: 0.15),
                        backgroundImage: entry.studentAvatarUrl != null
                            ? CachedNetworkImageProvider(
                                entry.studentAvatarUrl!,
                              )
                            : null,
                        child: entry.studentAvatarUrl == null
                            ? Text(
                                '$position',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isMe
                                      ? AppColors.brand
                                      : AppColors.warning,
                                ),
                              )
                            : null,
                      ),
                      title: Text(
                        isMe
                            ? '${entry.studentName ?? 'You'} (You)'
                            : (entry.studentName ?? 'Student'),
                        style: isMe
                            ? const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.brand,
                              )
                            : null,
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (isMe ? AppColors.brand : AppColors.warning)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '#$position',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isMe ? AppColors.brand : AppColors.warning,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

String _formatDateRange(EventModel event) {
  final start = event.startTime.toLocal();
  final end = event.endTime.toLocal();
  final sameDay =
      start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;
  if (sameDay) return DateFormat('E, d MMM yyyy').format(start);
  return '${DateFormat('E, d MMM').format(start)} – ${DateFormat('E, d MMM yyyy').format(end)}';
}

Future<bool> _showScheduleConflictSheet(
  BuildContext context, {
  required EventRegistrationModel conflictingReg,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ScheduleConflictSheet(conflictingReg: conflictingReg),
  );
  return result == true;
}

class _ScheduleConflictSheet extends StatelessWidget {
  const _ScheduleConflictSheet({required this.conflictingReg});

  final EventRegistrationModel conflictingReg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = conflictingReg.eventStartTime;
    final end = conflictingReg.eventEndTime;
    final timeRange = (start != null && end != null)
        ? '${DateFormat('E, d MMM · HH:mm').format(start.toLocal())} – '
              '${DateFormat('HH:mm').format(end.toLocal())}'
        : 'Time unavailable';
    final isWaitlisted = conflictingReg.status == RegistrationStatus.waitlisted;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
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
                  Icons.schedule,
                  color: AppColors.warning,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Schedule Conflict',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Registering for this event overlaps with one you\'re already '
            '${isWaitlisted ? 'waitlisted for' : 'registered for'}:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conflictingReg.eventTitle ?? 'Event',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 13,
                      color: AppColors.greyDark,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        timeRange,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ),
                  ],
                ),
                if (conflictingReg.clubName != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.group_outlined,
                        size: 13,
                        color: AppColors.greyDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        conflictingReg.clubName!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isWaitlisted ? 'Waitlisted' : 'Registered',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: AppColors.white,
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text(
                'Cancel That & Register Here',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Keep My Existing Registration'),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _showClassConflictSheet(
  BuildContext context, {
  required TimetableEntry conflictingClass,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ClassConflictSheet(conflictingClass: conflictingClass),
  );
  return result == true;
}

class _ClassConflictSheet extends StatelessWidget {
  const _ClassConflictSheet({required this.conflictingClass});

  final TimetableEntry conflictingClass;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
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
                  Icons.school_outlined,
                  color: AppColors.warning,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Class conflict',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Text(
            'This event overlaps with a class from your timetable:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.warning,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${conflictingClass.subjectCode} '
                        '(${conflictingClass.sessionTypeLabel})',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${conflictingClass.startTime} – '
                        '${conflictingClass.endTime}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                      if (conflictingClass.venue.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          conflictingClass.venue,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Register Anyway'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
