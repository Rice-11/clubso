library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    ref.listen(eventRegisterProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    // Watch registration at the top level so the bottom bar can react.
    final myRegAsync = profile != null
        ? ref.watch(
            myRegistrationProvider((
              eventId: eventId,
              profileId: profile.profileId,
            )),
          )
        : null;
    final myReg = myRegAsync?.asData?.value;
    final event = eventAsync.asData?.value;
    final isRegistered =
        myReg?.status == RegistrationStatus.registered ||
        myReg?.status == RegistrationStatus.waitlisted;
    final isCreator = event?.createdById == profile?.profileId;
    final isLeader = isCreator;

    return Scaffold(
      // ── Fixed bottom action bar ───────────────────────────────────────
      bottomNavigationBar: event != null && profile != null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: _buildBottomAction(
                  context: context,
                  ref: ref,
                  event: event,
                  profile: profile,
                  myReg: myReg,
                  isRegistered: isRegistered,
                  isCreator: isCreator,
                  isLeader: isLeader,
                ),
              ),
            )
          : null,
      body: eventAsync.when(
        skipLoadingOnReload: true,
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text('Failed to load event', style: theme.textTheme.bodyLarge),
        ),
        data: (event) => CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 220,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(shadows: [Shadow(blurRadius: 4)]),
                ),
                background: event.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: event.imageUrl!,
                        fit: BoxFit.cover,
                        color: Colors.black26,
                        colorBlendMode: BlendMode.darken,
                      )
                    : Container(color: AppColors.brandDark),
              ),
              actions: [
                if (isLeader)
                  IconButton(
                    icon: const Icon(Icons.people_outlined),
                    onPressed: () => context.pushNamed(
                      RouteNames.eventRegistrations,
                      pathParameters: {'id': eventId},
                    ),
                  ),
                if (kDebugMode &&
                    isLeader &&
                    event.eventType == EventType.event)
                  IconButton(
                    icon: const Icon(
                      Icons.qr_code_scanner,
                      color: Colors.amber,
                    ),
                    tooltip: 'DEV: Open scanner',
                    onPressed: () => context.pushNamed(
                      RouteNames.eventCheckIn,
                      pathParameters: {'id': eventId},
                    ),
                  ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status badges
                    Wrap(
                      spacing: 6,
                      children: [
                        _StatusBadge(event: event),
                        if (event.eventType == EventType.volunteer)
                          const _TypeBadge(),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Time & venue
                    _InfoRow(
                      icon: Icons.access_time,
                      text:
                          '${DateFormat('E, d MMM yyyy · HH:mm').format(event.startTime.toLocal())} '
                          '– ${DateFormat('HH:mm').format(event.endTime.toLocal())}',
                    ),
                    if (event.isOnline) ...[
                      const SizedBox(height: 6),
                      const _InfoRow(
                        icon: Icons.videocam_outlined,
                        text: 'Online event',
                      ),
                    ] else if (event.venueName != null) ...[
                      const SizedBox(height: 6),
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        text: event.venueName!,
                      ),
                    ],
                    if (event.delayMinutes != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.schedule,
                              color: AppColors.warning,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Delayed by ${event.delayMinutes} min'
                                '${event.delayReason != null ? ' — ${event.delayReason}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Registration stats
                    Row(
                      children: [
                        _StatBox(
                          label: 'Registered',
                          value: '${event.registeredCount}/${event.capacity}',
                        ),
                        const SizedBox(width: 12),
                        _StatBox(
                          label: 'Available',
                          value: event.isFull
                              ? 'Full'
                              : '${event.availableSpots}',
                          valueColor: event.isFull
                              ? AppColors.danger
                              : AppColors.success,
                        ),
                        if (event.hasWaitlist) ...[
                          const SizedBox(width: 12),
                          _StatBox(
                            label: 'Waitlist',
                            value: '${event.waitlistSize}',
                            valueColor: AppColors.warning,
                          ),
                        ],
                      ],
                    ),
                    if (event.hasWaitlist) ...[
                      const SizedBox(height: 8),
                      _WaitlistTile(
                        eventId: event.id,
                        waitlistSize: event.waitlistSize,
                        myReg: myReg,
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Description
                    Text(
                      'About',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(event.description, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 8),

                    // Moments entry (QR check-in events only)
                    if (event.requiresCheckIn && profile != null) ...[
                      const Divider(height: 1),
                      _MomentsRow(
                        event: event,
                        profileId: profile.profileId,
                        isLeader: isLeader,
                        isCheckedIn: myReg?.hasCheckedIn ?? false,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the primary action for the fixed bottom bar based on context.
  Widget? _buildBottomAction({
    required BuildContext context,
    required WidgetRef ref,
    required EventModel event,
    required dynamic profile,
    required dynamic myReg,
    required bool isRegistered,
    required bool isCreator,
    required bool isLeader,
  }) {
    // Draft — creator can submit for approval
    if (event.status == EventStatus.draft && isCreator) {
      return _SubmitForApprovalButton(event: event);
    }

    // Approved — creator can publish to make it visible to students
    if (event.status == EventStatus.approved && isCreator) {
      return _PublishEventButton(event: event);
    }

    // Leader with a QR check-in event within check-in window → scan button
    if (isLeader &&
        event.eventType == EventType.event &&
        event.requiresCheckIn &&
        event.isWithinCheckInWindow) {
      return FilledButton.icon(
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Scan Check-Ins'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: AppColors.black,
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(50),
        ),
        onPressed: () => context.pushNamed(
          RouteNames.eventCheckIn,
          pathParameters: {'id': eventId},
        ),
      );
    }

    // Leader — delay / cancel controls
    if (isLeader && event.status.canLeaderModify) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.pushNamed(
                RouteNames.eventDelay,
                pathParameters: {'id': eventId},
                extra: event.clubId ?? '',
              ),
              icon: const Icon(Icons.schedule),
              label: const Text('Delay'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.pushNamed(
                RouteNames.eventCancel,
                pathParameters: {'id': eventId},
                extra: event.clubId ?? '',
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              ),
            ),
          ),
        ],
      );
    }

    // Student registered but not yet checked in → prompt to show their QR
    if (!isLeader &&
        myReg != null &&
        myReg.status == RegistrationStatus.registered &&
        !myReg.hasCheckedIn &&
        event.eventType == EventType.event &&
        event.isWithinCheckInWindow) {
      return OutlinedButton.icon(
        icon: const Icon(Icons.qr_code),
        label: const Text('Show My QR to Check In'),
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(50),
        ),
        onPressed: () => context.pushNamed(RouteNames.digitalId),
      );
    }

    // Attendee — register / cancel registration
    if (event.status.isVisible && !isLeader) {
      return isRegistered
          ? OutlinedButton(
              onPressed: myReg?.id != null
                  ? () async {
                      await ref
                          .read(eventRegisterProvider.notifier)
                          .cancel(
                            myReg!.id,
                            eventId: event.id,
                            profileId: profile.profileId,
                          );
                    }
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text('Cancel Registration'),
            )
          : FilledButton(
              onPressed: () async {
                // QR check-in requires an official university student ID.
                // Prompt the user to add it if it hasn't been filled in yet.
                if (profile.studentId.isEmpty) {
                  if (!context.mounted) return;
                  await showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Student ID required'),
                      content: const Text(
                        'Your university student ID number is needed for event '
                        'check-in via QR. Please add it to your profile first.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Later'),
                        ),
                        FilledButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            context.pushNamed(RouteNames.editProfile);
                          },
                          child: const Text('Add Student ID'),
                        ),
                      ],
                    ),
                  );
                  return;
                }
                final joiningWaitlist = event.isFull;
                final ok = await ref
                    .read(eventRegisterProvider.notifier)
                    .register(eventId: event.id, profileId: profile.profileId);
                if (ok && context.mounted) {
                  AppToast.showSuccess(
                    context,
                    joiningWaitlist
                        ? 'Added to waitlist!'
                        : 'Registered successfully!',
                  );
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: AppColors.black,
                disabledBackgroundColor: AppColors.grey,
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(50),
              ),
              child: Text(
                event.isFull ? 'Join Waitlist' : 'Register',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            );
    }

    return null;
  }
}

class _SubmitForApprovalButton extends ConsumerWidget {
  const _SubmitForApprovalButton({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(createEventProvider);
    return FilledButton.icon(
      onPressed: state.isLoading
          ? null
          : () async {
              await ref
                  .read(createEventProvider.notifier)
                  .submitForApproval(event.id);
              if (context.mounted) {
                AppToast.showSuccess(
                  context,
                  'Event submitted for admin approval',
                );
              }
            },
      icon: const Icon(Icons.send_outlined),
      label: const Text('Submit for Approval'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: AppColors.black,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    return FilledButton.icon(
      onPressed: state.isLoading
          ? null
          : () async {
              final ok = await ref
                  .read(createEventProvider.notifier)
                  .publishEvent(event.id);
              if (context.mounted) {
                if (ok) {
                  AppToast.showSuccess(
                    context,
                    'Event published! Students can now see and register.',
                  );
                } else {
                  AppToast.showError(context, 'Failed to publish event');
                }
              }
            },
      icon: const Icon(Icons.public),
      label: const Text('Publish Event'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.success,
        foregroundColor: AppColors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    switch (event.status) {
      case EventStatus.published:
        color = AppColors.success;
      case EventStatus.delayed:
        color = AppColors.warning;
      case EventStatus.cancelled:
        color = AppColors.danger;
      default:
        color = AppColors.greyDark;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        event.status.displayLabel,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'Volunteer',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: AppColors.info,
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
            ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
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
    required this.isCheckedIn,
  });

  final EventModel event;
  final String profileId;
  final bool isLeader;
  final bool isCheckedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // S6: hide for non-checked-in, non-leader users
    if (!isCheckedIn && !isLeader) return const SizedBox.shrink();

    final bucketAsync = ref.watch(momentBucketProvider(event.id));
    final photoCount = bucketAsync.asData?.value?.photos.length ?? 0;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.photo_library_outlined, color: AppColors.brand),
      title: const Text('Moments'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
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
      onTap: () => context.pushNamed(
        RouteNames.momentBucket,
        pathParameters: {'id': event.id},
        queryParameters: {'title': event.title},
        extra: {
          'isLeader': isLeader,
          'isCheckedIn': isCheckedIn,
          'eventEndTime': event.endTime.toIso8601String(),
        },
      ),
    );
  }
}

// ─────────────────────────────────────────
// Waitlist tile + bottom sheet
// ─────────────────────────────────────────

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

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.brandLight.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: valueColor ?? AppColors.black,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}
