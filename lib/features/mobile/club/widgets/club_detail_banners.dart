part of '../screens/club_detail_screen.dart';

class _PendingApplicationBanner extends StatelessWidget {
  const _PendingApplicationBanner({required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final isAwaiting = status == ApplicationStatus.approvedPendingStudent;
    final color = isAwaiting ? AppColors.info : AppColors.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isAwaiting
                ? Icons.mark_email_unread_outlined
                : Icons.hourglass_top_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isAwaiting
                  ? 'Awaiting your response — check My Applications'
                  : 'Application pending review',
              style: TextStyle(fontSize: 13, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ClubStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color;
    switch (status) {
      case ClubStatus.active:
        color = AppColors.success;
      case ClubStatus.pending:
        color = AppColors.warning;
      case ClubStatus.suspended:
        color = AppColors.danger;
      case ClubStatus.inactive:
        color = AppColors.warning;
      case ClubStatus.dissolved:
        color = AppColors.greyDark;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.value[0].toUpperCase() + status.value.substring(1),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class _DeactivatedBanner extends StatelessWidget {
  const _DeactivatedBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pause_circle_outline,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Club Deactivated',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'This club has been deactivated by admin. Club activities are suspended, including new posts and applications.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DissolvedBanner extends StatelessWidget {
  const _DissolvedBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.gpp_bad_outlined,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Club Dissolved',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'This club has been dissolved. Club activities are permanently disabled.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuspensionBanner extends ConsumerWidget {
  const _SuspensionBanner({required this.club, required this.profileId});

  final ClubModel club;
  final String? profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final hasPendingAppeal = profileId != null
        ? ref
              .watch(
                pendingAppealProvider((clubId: club.id, profileId: profileId!)),
              )
              .asData
              ?.value
        : null;
    final alreadyAppealed = hasPendingAppeal != null;

    String periodText;
    if (club.suspendedUntil != null) {
      final remaining = club.suspendedUntil!.difference(DateTime.now());
      if (remaining.isNegative) {
        periodText = 'Suspension period has ended — pending review.';
      } else if (remaining.inDays > 0) {
        periodText =
            'Suspended for ${remaining.inDays} more day${remaining.inDays == 1 ? '' : 's'}.';
      } else {
        periodText =
            'Suspended for ${remaining.inHours} more hour${remaining.inHours == 1 ? '' : 's'}.';
      }
    } else {
      periodText = 'Suspended indefinitely.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.block, color: AppColors.danger, size: 20),
              const SizedBox(width: 8),
              Text(
                'Club Suspended',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            periodText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (club.suspensionReason != null &&
              club.suspensionReason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Reason: ${club.suspensionReason}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (profileId != null) ...[
            if (alreadyAppealed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.hourglass_top,
                      size: 16,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your appeal is under review',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.info,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => SuspensionAppealSheet.show(context, club.id),
                  icon: const Icon(Icons.gavel, size: 16),
                  label: const Text('Submit an Appeal'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MemberSuspensionBanner extends ConsumerWidget {
  const _MemberSuspensionBanner({
    required this.membership,
    required this.clubId,
    this.profileId,
  });

  final ClubMembershipModel membership;
  final String clubId;
  final String? profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final untilStr = membership.suspendedUntil != null
        ? DateFormat('d MMM yyyy').format(membership.suspendedUntil!.toLocal())
        : 'indefinitely';

    final appealAsync = profileId != null
        ? ref.watch(
            pendingAppealProvider((clubId: clubId, profileId: profileId!)),
          )
        : null;
    final hasAppeal = appealAsync?.asData?.value != null;

    return _SectionCard(
      title: 'Membership Suspended',
      titleColor: AppColors.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.pause_circle_outline,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Suspended until $untilStr',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          if (membership.suspensionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Reason: ${membership.suspensionReason}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (hasAppeal)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.info,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your appeal is being reviewed',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.info,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (profileId != null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  builder: (_) => SuspensionAppealSheet(clubId: clubId),
                ),
                icon: const Icon(Icons.gavel_outlined),
                label: const Text('Submit Appeal'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberBanBanner extends StatelessWidget {
  const _MemberBanBanner({required this.membership});

  final ClubMembershipModel membership;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Banned from Club',
      titleColor: AppColors.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.block, color: AppColors.danger, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'You have been permanently banned from this club.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
          if (membership.banReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Reason: ${membership.banReason}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
