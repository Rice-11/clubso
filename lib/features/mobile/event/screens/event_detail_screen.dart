library;

import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/dev_tools_provider.dart';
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
    final hasVerifiedCheckIn = myReg?.hasCheckedIn == true;

    // Pre-fetch all registrations so the schedule engine can check conflicts
    // without a round-trip at the moment the Register button is tapped.
    final myRegs = profile != null
        ? (ref.watch(myEventsProvider(profile.profileId)).asData?.value ?? [])
        : <EventRegistrationModel>[];
    // Pre-load timetable for class-conflict detection.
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
                  if (ref.watch(devToolsEnabledProvider) &&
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
                  if (ref.watch(devToolsEnabledProvider) &&
                      isLeader &&
                      event.eventType == EventType.volunteer)
                    IconButton(
                      icon: const Icon(Icons.checklist, color: Colors.amber),
                      tooltip: 'DEV: Mark attendance',
                      onPressed: () => context.pushNamed(
                        RouteNames.presenceMarking,
                        pathParameters: {'id': event.id},
                      ),
                    ),
                ],
              ),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero image — contained card with mixed corner radius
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
                          // Title
                          Text(
                            event.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Status badges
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

                          // Time row
                          _InfoRow(
                            icon: Icons.access_time_outlined,
                            text:
                                '${DateFormat('HH:mm').format(event.startTime.toLocal())} '
                                '– ${DateFormat('HH:mm').format(event.endTime.toLocal())}',
                          ),
                          const SizedBox(height: 6),
                          // Date row — shows range if multi-day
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
                          // Status banner — green / yellow / red depending on state.
                          if (event.status == EventStatus.published ||
                              event.status == EventStatus.delayed ||
                              event.status == EventStatus.cancelled) ...[
                            const SizedBox(height: 12),
                            _EventStatusBanner(event: event),
                          ],
                          const SizedBox(height: 16),

                          // Available seats section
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

                          // Description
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

                          // Agenda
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

                          // Missed event banner
                          if (!isLeader &&
                              myReg?.status == RegistrationStatus.missing) ...[
                            const SizedBox(height: 8),
                            _MissedEventBanner(event: event),
                          ],

                          // Organiser + Moments — combined card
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

                          // Check-in dispute — attended non-leaders only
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

  /// Builds the primary action for the fixed bottom bar based on context.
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

    // 1. Approved — creator can publish to make it visible to students
    if (event.status == EventStatus.approved && isCreator) {
      return _PublishEventButton(event: event);
    }

    // 1b. Draft or rejected — creator can update and submit quickly.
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

    // 3. Leader + regular event during ongoing phase → scan button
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

    // 4. Leader + volunteer event — show Mark Attendance during the event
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

    // 5. Leader + regular event has ended → keep Moments access in completed.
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

    // 6. Leader + volunteer event has ended (published or delayed) → post-event actions.
    //    Volunteer: Mark Attendance + Complete side by side (E19: can mark after).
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

    // 6b. Leader + completed volunteer event → Moments + Duplicate side by side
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

    // 7. Leader — delay / cancel while event is still on-schedule.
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

    // 8. Student who has not verified check-in yet during ongoing phase → show QR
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

    // 8b. Student with verified check-in during event → open Event Moments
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

    // 8c. Rejected — creator can update and resubmit.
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

    // 9. Student — register / cancel while event is still on-schedule.
    if (isPublishedOrDelayed && isOnSchedule && !isLeader) {
      // If the registration deadline has passed and the student isn't already
      // registered/waitlisted, show a closed pill — no action possible.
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
                // 1. QR check-in requires an official university student ID.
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

                // 2. Schedule conflict check — runs on-device, no round-trip.
                final conflict = ScheduleEngine.checkConflict(
                  event,
                  myRegs,
                  timetableEntries: timetableEntries,
                );
                if (conflict.hasConflict && context.mounted) {
                  if (conflict.isClassConflict) {
                    // Class conflict: warn but let the student decide.
                    final proceed = await _showClassConflictSheet(
                      context,
                      conflictingClass: conflict.conflictingClass!,
                    );
                    if (!proceed || !context.mounted) return;
                  } else {
                    // Event conflict: offer to cancel the other registration.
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

                // 3. Register (or join waitlist).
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

    // Don't show the row for past events or when the default (start time) is
    // effectively in the past but hasn't been crossed yet — keep UI clean.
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
    // Only attended users and leaders can see the Moments row.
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

// ─────────────────────────────────────────
// Organiser row
// ─────────────────────────────────────────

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

// ─────────────────────────────────────────────────────────────────────────────
// Schedule conflict bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

/// Shows a bottom sheet informing the student of a schedule conflict.
/// Returns true if they want to cancel the conflicting registration and
/// register for the new event, false if they want to keep the existing one.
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
          // Handle bar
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

          // Title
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

          // Conflicting event card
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

          // Action buttons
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

// ─────────────────────────────────────────
// Event status banner
// ─────────────────────────────────────────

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

// ─────────────────────────────────────────
// Seats card
// ─────────────────────────────────────────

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
  const _StatBox({required this.label, required this.value, this.valueColor});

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

// ─────────────────────────────────────────
// Missed-event info banner
// ─────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// Check-in dispute
// ─────────────────────────────────────────────────────────────────────────────

/// Shown when the student has NOT yet disputed — lets them tap to report.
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
      // Invalidate so the screen re-renders with the disputed banner.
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

/// Shown after the dispute has been filed — replaces the tile.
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

// ─────────────────────────────────────────────────────────────────────────────
// Missed-event info banner
// ─────────────────────────────────────────────────────────────────────────────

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

// ─────────────────────────────────────────────────────────────────────────────
// Class conflict bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

/// Shows a warning when the event overlaps with a class from the student's
/// timetable. Returns true if they choose to register anyway.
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
          // Handle bar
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

          // Title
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

          // Class card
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

          // Actions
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
