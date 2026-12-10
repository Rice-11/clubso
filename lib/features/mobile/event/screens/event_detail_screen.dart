library;

import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import 'event_cancel_screen.dart';
import 'event_delay_screen.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../edge/schedule_engine/schedule_engine.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../providers/providers.dart';
import '../repositories/event_repository.dart';
import '../../club/providers/providers.dart';
import '../../profile/providers/profile_provider.dart';
import '../../timetable/models/timetable_entry_model.dart';
import '../../timetable/providers/timetable_providers.dart';

part '../widgets/event_detail_sections.dart';
part '../widgets/event_detail_sheets.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);
    ref.watch(eventNowProvider);

    ref.listen(eventRegisterProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final myRegAsync = profile != null
        ? ref.watch(
            myRegistrationProvider((
              eventId: eventId,
              profileId: profile.profileId,
            )),
          )
        : null;
    final myReg = myRegAsync?.asData?.value;
    final hasVerifiedCheckIn = myReg?.hasCheckedIn == true;

    // Load registrations and timetable ahead of time so conflict checks are instant when tapping Register.
    final myRegs = profile != null
        ? (ref.watch(myEventsProvider(profile.profileId)).asData?.value ?? [])
        : <EventRegistrationModel>[];
    final timetableEntries = ref.watch(timetableProvider).entries;
    final event = eventAsync.asData?.value;
    final isRegistered =
        myReg?.status == RegistrationStatus.registered ||
        myReg?.status == RegistrationStatus.waitlisted;
    final membershipAsync = profile != null && event?.clubId != null
        ? ref.watch(
            clubMembershipProvider((
              clubId: event!.clubId!,
              profileId: profile.profileId,
            )),
          )
        : null;
    final isCreator = event?.createdById == profile?.profileId;
    final isLeader =
        isCreator ||
        (membershipAsync?.asData?.value?.role.canManageClub ?? false);

    return Scaffold(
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
                  myRegs: myRegs,
                  timetableEntries: timetableEntries,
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
        data: (event) => RefreshIndicator(
          color: AppColors.brand,
          onRefresh: () async {
            ref.invalidate(eventDetailProvider(eventId));
            if (profile != null) {
              ref.invalidate(
                myRegistrationProvider((
                  eventId: eventId,
                  profileId: profile.profileId,
                )),
              );
            }
            await ref.read(eventDetailProvider(eventId).future);
          },
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                centerTitle: true,
                title: Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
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
                ],
              ),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(26),
                          topRight: Radius.circular(26),
                          bottomLeft: Radius.circular(12),
                          bottomRight: Radius.circular(12),
                        ),
                        child: SizedBox(
                          height: 215,
                          width: double.infinity,
                          child: event.imageUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: event.imageUrl!,
                                  fit: BoxFit.cover,
                                )
                              : Container(color: AppColors.grey),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 10),

                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _StatusBadge(event: event),
                              if (event.eventType == EventType.volunteer)
                                const _TypeBadge(),
                              if (event.categoryName != null)
                                _CategoryChip(label: event.categoryName!),
                            ],
                          ),
                          const SizedBox(height: 12),

                          _InfoRow(
                            icon: Icons.access_time_outlined,
                            text:
                                '${DateFormat('HH:mm').format(event.startTime.toLocal())} '
                                '– ${DateFormat('HH:mm').format(event.endTime.toLocal())}',
                          ),
                          const SizedBox(height: 6),
                          _InfoRow(
                            icon: Icons.calendar_today_outlined,
                            text: _formatDateRange(event),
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
                          if (event.status == EventStatus.published ||
                              event.status == EventStatus.delayed ||
                              event.status == EventStatus.cancelled) ...[
                            const SizedBox(height: 12),
                            _EventStatusBanner(event: event),
                          ],
                          const SizedBox(height: 16),

                          Text(
                            'Available Seats',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _SeatsCard(event: event),
                          if ((event.status == EventStatus.published ||
                                  event.status == EventStatus.delayed) &&
                              event.isRegistrationOpen) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.lock_clock_outlined,
                                  size: 13,
                                  color: AppColors.greyDark,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Registration closes ${DateFormat('E, d MMM · HH:mm').format(event.effectiveDeadline.toLocal())}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.greyDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (event.hasWaitlist) ...[
                            const SizedBox(height: 8),
                            _WaitlistTile(
                              eventId: event.id,
                              waitlistSize: event.waitlistSize,
                              myReg: myReg,
                            ),
                          ],
                          const SizedBox(height: 16),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.grey),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'About',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  event.description,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),

                          if (event.agenda != null &&
                              event.agenda!.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'Agenda',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...event.agenda!
                                .split('\n')
                                .where((l) => l.trim().isNotEmpty)
                                .map(
                                  (line) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 5,
                                          height: 5,
                                          margin: const EdgeInsets.only(
                                            top: 7,
                                            right: 8,
                                          ),
                                          decoration: const BoxDecoration(
                                            color: AppColors.brand,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            line.trim(),
                                            style: theme.textTheme.bodyMedium,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          ],

                          if (!isLeader &&
                              myReg?.status == RegistrationStatus.missing) ...[
                            const SizedBox(height: 8),
                            _MissedEventBanner(event: event),
                          ],

                          if (event.clubName != null || profile != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.grey),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (event.clubName != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      child: _OrganizerRow(event: event),
                                    ),
                                  if (event.clubName != null &&
                                      profile != null &&
                                      (isLeader ||
                                          (hasVerifiedCheckIn &&
                                              event.runtimePhase ==
                                                  EventRuntimePhase.ongoing)))
                                    const Divider(
                                      height: 1,
                                      indent: 0,
                                      endIndent: 0,
                                    ),
                                  if (profile != null)
                                    _MomentsRow(
                                      event: event,
                                      profileId: profile.profileId,
                                      isLeader: isLeader,
                                      isAttended:
                                          hasVerifiedCheckIn &&
                                          event.runtimePhase ==
                                              EventRuntimePhase.ongoing,
                                    ),
                                ],
                              ),
                            ),
                          ],

                          if (!isLeader &&
                              myReg != null &&
                              myReg.hasCheckedIn) ...[
                            const SizedBox(height: 8),
                            myReg.isDisputed
                                ? _DisputedBanner(reason: myReg.disputeReason)
                                : _DisputeCheckInTile(
                                    registrationId: myReg.id,
                                    eventId: eventId,
                                    profileId: profile?.profileId ?? '',
                                  ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _buildBottomAction({
    required BuildContext context,
    required WidgetRef ref,
    required EventModel event,
    required dynamic profile,
    required dynamic myReg,
    required List<EventRegistrationModel> myRegs,
    required List<TimetableEntry> timetableEntries,
    required bool isRegistered,
    required bool isCreator,
    required bool isLeader,
  }) {
    final isPublishedOrDelayed =
        event.status == EventStatus.published ||
        event.status == EventStatus.delayed;
    final isOnSchedule = event.runtimePhase == EventRuntimePhase.onSchedule;
    final isOngoing = event.runtimePhase == EventRuntimePhase.ongoing;
    final isFinished = event.runtimePhase == EventRuntimePhase.finished;
    final isWaitlisted = myReg?.status == RegistrationStatus.waitlisted;

    if (event.status == EventStatus.approved && isCreator) {
      return _PublishEventButton(event: event);
    }

    if (event.status == EventStatus.draft && isCreator) {
      return OutlinedButton.icon(
        onPressed: () => context.pushNamed(
          RouteNames.createEvent,
          queryParameters: {'clubId': event.clubId ?? ''},
          extra: event,
        ),
        icon: const Icon(Icons.edit_note_outlined),
        label: const Text('Edit & Submit'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.brand,
          side: const BorderSide(color: AppColors.brand),
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(52),
        ),
      );
    }

    if (isLeader &&
        event.eventType == EventType.event &&
        isPublishedOrDelayed &&
        isOngoing) {
      return AppFilledButton(
        onPressed: () => context.pushNamed(
          RouteNames.eventCheckIn,
          pathParameters: {'id': eventId},
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.qr_code_scanner),
            SizedBox(width: 8),
            Text('Scan Check-Ins'),
          ],
        ),
      );
    }

    if (isLeader &&
        event.eventType == EventType.volunteer &&
        isPublishedOrDelayed &&
        isOngoing) {
      return AppFilledButton(
        onPressed: () => context.pushNamed(
          RouteNames.presenceMarking,
          pathParameters: {'id': eventId},
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.checklist),
            SizedBox(width: 8),
            Text('Mark Attendance'),
          ],
        ),
      );
    }

    if (isLeader &&
        event.eventType == EventType.event &&
        (isPublishedOrDelayed || event.status == EventStatus.completed) &&
        isFinished) {
      return _buildMomentsButton(
        context: context,
        event: event,
        isLeader: true,
        label: 'Check Photo Moments',
      );
    }

    // Leaders can still mark volunteer attendance after the event ends.
    if (isLeader &&
        event.eventType == EventType.volunteer &&
        isPublishedOrDelayed &&
        isFinished) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.checklist),
              label: const Text('Attendance'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brand,
                side: const BorderSide(color: AppColors.brand),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => context.pushNamed(
                RouteNames.presenceMarking,
                pathParameters: {'id': eventId},
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _CompleteEventButton(event: event)),
        ],
      );
    }

    if (isLeader &&
        event.eventType == EventType.volunteer &&
        event.status == EventStatus.completed) {
      return Row(
        children: [
          Expanded(
            child: AppFilledButton(
              onPressed: () => context.pushNamed(
                RouteNames.momentBucket,
                pathParameters: {'id': event.id},
                queryParameters: {'title': event.title},
                extra: {
                  'isLeader': true,
                  'isAttended': true,
                  'eventStartTime': event.effectiveStartTime.toIso8601String(),
                  'eventEndTime': event.effectiveEndTime.toIso8601String(),
                },
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.photo_library_outlined),
                  SizedBox(width: 8),
                  Text('Moments'),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Duplicate'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brand,
                side: const BorderSide(color: AppColors.brand),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => context.pushNamed(
                RouteNames.createEvent,
                queryParameters: {'clubId': event.clubId ?? ''},
                extra: event,
              ),
            ),
          ),
        ],
      );
    }

    if (isLeader && event.status.canLeaderModify && isOnSchedule) {
      return Row(
        children: [
          Expanded(
            child: AppFilledButton(
              backgroundColor: AppColors.black,
              onPressed: () => EventDelaySheet.show(
                context,
                eventId: eventId,
                clubId: event.clubId ?? '',
                universityId: event.universityId,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.schedule),
                  SizedBox(width: 8),
                  Text('Delay'),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AppFilledButton(
              backgroundColor: AppColors.danger,
              onPressed: () => EventCancelSheet.show(
                context,
                eventId: eventId,
                clubId: event.clubId ?? '',
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cancel_outlined),
                  SizedBox(width: 8),
                  Text('Cancel'),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (!isLeader &&
        myReg != null &&
        !myReg.hasCheckedIn &&
        event.eventType == EventType.event &&
        isPublishedOrDelayed &&
        (myReg.status == RegistrationStatus.registered ||
            myReg.status == RegistrationStatus.attended) &&
        isOngoing) {
      return OutlinedButton.icon(
        icon: const Icon(Icons.qr_code),
        label: const Text('Show My QR to Check In'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.brand,
          side: const BorderSide(color: AppColors.brand),
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(52),
        ),
        onPressed: () => context.pushNamed(RouteNames.digitalId),
      );
    }

    if (!isLeader &&
        myReg != null &&
        myReg.hasCheckedIn &&
        isPublishedOrDelayed &&
        isOngoing) {
      return _buildMomentsButton(
        context: context,
        event: event,
        isLeader: false,
        label: 'Open Event Moments',
      );
    }

    if (isCreator && event.status == EventStatus.rejected) {
      return OutlinedButton.icon(
        onPressed: () => context.pushNamed(
          RouteNames.createEvent,
          queryParameters: {'clubId': event.clubId ?? ''},
          extra: event,
        ),
        icon: const Icon(Icons.edit_note_outlined),
        label: const Text('Edit & Resubmit'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.brand,
          side: const BorderSide(color: AppColors.brand),
          shape: const StadiumBorder(),
          minimumSize: const Size.fromHeight(52),
        ),
      );
    }

    if (isPublishedOrDelayed && isOnSchedule && !isLeader) {
      // Show a disabled closed button if the deadline passed and the user never signed up.
      if (!event.isRegistrationOpen && !isRegistered) {
        return const AppFilledButton(
          onPressed: null,
          backgroundColor: AppColors.greyDark,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline_rounded, size: 16),
              SizedBox(width: 8),
              Text('Registration Closed'),
            ],
          ),
        );
      }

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
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(
                isWaitlisted ? 'Cancel Waitlist' : 'Cancel Registration',
              ),
            )
          : AppFilledButton(
              backgroundColor: event.isFull
                  ? AppColors.warning
                  : AppColors.brand,
              onPressed: () async {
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

                final conflict = ScheduleEngine.checkConflict(
                  event,
                  myRegs,
                  timetableEntries: timetableEntries,
                );
                if (conflict.hasConflict && context.mounted) {
                  if (conflict.isClassConflict) {
                    final proceed = await _showClassConflictSheet(
                      context,
                      conflictingClass: conflict.conflictingClass!,
                    );
                    if (!proceed || !context.mounted) return;
                  } else {
                    final shouldSwitch = await _showScheduleConflictSheet(
                      context,
                      conflictingReg: conflict.conflictingRegistration!,
                    );
                    if (!shouldSwitch || !context.mounted) return;

                    final cr = conflict.conflictingRegistration!;
                    await ref
                        .read(eventRegisterProvider.notifier)
                        .cancel(
                          cr.id,
                          eventId: cr.eventId,
                          profileId: profile.profileId,
                        );
                    if (!context.mounted) return;
                  }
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
              child: Text(event.isFull ? 'Join Waitlist' : 'Register'),
            );
    }

    return null;
  }

  AppFilledButton _buildMomentsButton({
    required BuildContext context,
    required EventModel event,
    required bool isLeader,
    required String label,
  }) {
    return AppFilledButton(
      onPressed: () => context.pushNamed(
        RouteNames.momentBucket,
        pathParameters: {'id': event.id},
        queryParameters: {'title': event.title},
        extra: {
          'isLeader': isLeader,
          'isAttended': true,
          'eventStartTime': event.effectiveStartTime.toIso8601String(),
          'eventEndTime': event.effectiveEndTime.toIso8601String(),
        },
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.photo_library_outlined),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}
