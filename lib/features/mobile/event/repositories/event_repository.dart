import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../badges/services/services.dart';
import '../../notification/models/notification_model.dart';
import '../../notification/repositories/notification_repository.dart';
import '../../social/models/moment_bucket_model.dart';
import '../../social/models/post_model.dart';
import '../../social/repositories/social_repository.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../models/venue_model.dart';

part 'event_registration_repository_part.dart';
part 'event_venue_repository_part.dart';
part 'event_moment_repository_part.dart';

class EventRepository {
  EventRepository._();
  static final EventRepository instance = EventRepository._();

  SupabaseClient get _client => SupabaseService.client;
  static const _activeDiscoveryStatuses = ['published', 'delayed'];

  bool _isAutoCompletableStatus(EventStatus status) =>
      status == EventStatus.published || status == EventStatus.delayed;

  DateTime _effectiveStartForStatus({
    required DateTime start,
    required EventStatus status,
    int? delayMinutes,
  }) {
    if (delayMinutes == null ||
        status == EventStatus.delayed ||
        !status.isAccepted) {
      return start;
    }
    return start.add(Duration(minutes: delayMinutes));
  }

  Future<void> _ensureClubIsActiveForActions(String clubId) async {
    try {
      final clubRow = await _client
          .from(Tables.club)
          .select('status')
          .eq('id', clubId)
          .maybeSingle();
      if (clubRow == null) {
        throw NotFoundException.club(clubId);
      }

      final clubStatus = (clubRow['status'] as String?)?.toLowerCase() ?? '';
      if (clubStatus == 'suspended') {
        throw BusinessRuleException.clubSuspended();
      }
      if (clubStatus == 'inactive') {
        throw const BusinessRuleException(
          'This club has been deactivated. All club activities are suspended.',
        );
      }
      if (clubStatus != 'active') {
        throw BusinessRuleException.clubNotActive();
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> _ensureEventClubIsActiveForActions(String eventId) async {
    try {
      final row = await _client
          .from(Tables.event)
          .select('club_id')
          .eq('id', eventId)
          .maybeSingle();
      if (row == null) {
        throw NotFoundException.event(eventId);
      }

      final clubId = row['club_id'] as String?;
      if (clubId == null || clubId.trim().isEmpty) return;
      await _ensureClubIsActiveForActions(clubId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<EventModel>> getEvents({
    required String universityId,
    String? clubId,
    EventType? eventType,
    bool upcomingOnly = true,
  }) async {
    try {
      var query = _client
          .from(Tables.event)
          .select('''
            *,
            club:club(id, name, logo_url)
            ''')
          .eq('university_id', universityId)
          .inFilter('status', _activeDiscoveryStatuses);

      if (clubId != null) query = query.eq('club_id', clubId);
      if (eventType != null) query = query.eq('event_type', eventType.value);
      if (upcomingOnly) {
        // Filter by end time (not start time) so events happening right now still show up.
        query = query.gte('end_time', DateTime.now().toUtc().toIso8601String());
      }

      final data = await query.order('start_time');
      return (data as List).map((e) => EventModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<EventModel> getEvent(String eventId) async {
    try {
      final data = await _client
          .from(Tables.event)
          .select('''
            *,
            club:club(id, name, logo_url)
            ''')
          .eq('id', eventId)
          .single();
      var event = EventModel.fromJson(data);
      if (_isAutoCompletableStatus(event.status) &&
          event.runtimePhase == EventRuntimePhase.finished) {
        await _client
            .from(Tables.event)
            .update({'status': EventStatus.completed.value})
            .eq('id', eventId)
            .inFilter('status', _activeDiscoveryStatuses);
        markMissingAttendees(eventId).ignore();
        event = event.copyWith(status: EventStatus.completed);
      }
      return event;
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') throw NotFoundException.event(eventId);
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<EventModel>> getClubEvents(String clubId) async {
    try {
      final data = await _client
          .from(Tables.event)
          .select()
          .eq('club_id', clubId)
          .order('created_at', ascending: false);

      return (data as List).map((e) => EventModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Marks the event done, then marks no-show registrants as missing.
  Future<void> completeEvent(String eventId) async {
    try {
      await _client
          .from(Tables.event)
          .update({'status': EventStatus.completed.value})
          .eq('id', eventId);
      try {
        await BadgeAutomationService.instance.onEventCompleted(
          eventId: eventId,
        );
      } on AppException catch (e) {
        debugPrint('[EventRepository] completeEvent badge automation: $e');
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
    // Don't fail the completion if marking no-shows fails.
    markMissingAttendees(eventId).ignore();
  }

  Future<void> markMissingAttendees(String eventId) async {
    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({'status': RegistrationStatus.missing.value})
          .eq('event_id', eventId)
          .inFilter('status', ['registered', 'waitlisted'])
          .isFilter('checked_in_at', null);
    } catch (e) {
      debugPrint('[EventRepository] markMissingAttendees: $e');
    }
  }

  /// Cancels all upcoming events on this date and notifies everyone registered.
  Future<void> massCancelTodayEvents({
    required String universityId,
    required DateTime date,
    required String reason,
  }) async {
    final dayStart = DateTime.utc(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    late final List<Map<String, dynamic>> events;
    try {
      final rows = await _client
          .from(Tables.event)
          .select('id, title')
          .eq('university_id', universityId)
          .inFilter('status', ['published', 'approved', 'pending_approval'])
          .gte('start_time', dayStart.toIso8601String())
          .lt('start_time', dayEnd.toIso8601String());
      events = (rows as List).cast<Map<String, dynamic>>();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    for (final event in events) {
      try {
        await cancelEvent(eventId: event['id'] as String, reason: reason);
      } catch (e) {
        debugPrint('[EventRepository] massCancelTodayEvents: $e');
      }
    }
  }

  /// Quietly marks past events for this club as completed; never throws.
  Future<void> autoCompleteExpiredClubEvents(String clubId) async {
    try {
      await _client
          .from(Tables.event)
          .update({'status': EventStatus.completed.value})
          .eq('club_id', clubId)
          .inFilter('status', _activeDiscoveryStatuses)
          .lt('end_time', DateTime.now().toUtc().toIso8601String());
    } catch (e) {
      debugPrint('[EventRepository] autoCompleteExpiredClubEvents: $e');
    }
  }

  /// Quietly marks past events for this university as completed; never throws.
  Future<void> autoCompleteExpiredEvents(String universityId) async {
    try {
      await _client
          .from(Tables.event)
          .update({'status': EventStatus.completed.value})
          .eq('university_id', universityId)
          .inFilter('status', _activeDiscoveryStatuses)
          .lt('end_time', DateTime.now().toUtc().toIso8601String());
    } catch (e) {
      debugPrint('[EventRepository] autoCompleteExpiredEvents: $e');
    }
  }

  Duration _timeUntil(DateTime target) =>
      target.toUtc().difference(DateTime.now().toUtc());

  void _validateEventScheduleWindow(DateTime startTime) {
    final untilStart = _timeUntil(startTime);
    final minLead = Duration(days: AppConstants.minEventLeadDays);
    final maxLead = Duration(days: AppConstants.maxEventAdvanceDays);

    if (untilStart < minLead) {
      throw ValidationException(
        'Events must be scheduled at least ${AppConstants.minEventLeadDays} days in advance.',
      );
    }
    if (untilStart > maxLead) {
      throw ValidationException(
        'Events can only be scheduled up to ${AppConstants.maxEventAdvanceDays} days ahead.',
      );
    }
  }

  @visibleForTesting
  void validateEventScheduleWindowForTest(DateTime startTime) {
    _validateEventScheduleWindow(startTime);
  }

  ({bool shouldWarn, bool shouldBlock, int daysUntilStart})
  evaluatePublishTiming(DateTime startTime) {
    final untilStart = _timeUntil(startTime);
    final daysUntilStart = untilStart.inDays;
    final shouldWarn = daysUntilStart < AppConstants.publishWarnBeforeDays;
    final shouldBlock = daysUntilStart < AppConstants.publishBlockBeforeDays;
    return (
      shouldWarn: shouldWarn,
      shouldBlock: shouldBlock,
      daysUntilStart: daysUntilStart,
    );
  }

  /// Creates an event and sends it straight to admin approval.
  Future<EventModel> createEvent({
    required String clubId,
    required String createdById,
    required String universityId,
    required String title,
    required String description,
    required DateTime startTime,
    required DateTime endTime,
    EventType eventType = EventType.event,
    String? venueId,
    String? venueName,
    bool isOnline = false,
    String? onlineLink,
    int? capacity,
    bool requiresCheckIn = true,
    DateTime? registrationDeadline,
    String? categoryName,
    String? agenda,
  }) async {
    await _ensureClubIsActiveForActions(clubId);
    _validateEventScheduleWindow(startTime);
    if (!isOnline && venueId != null) {
      validatePhysicalVenueBookingWindow(
        startTime: startTime,
        endTime: endTime,
      );
    }
    try {
      final data = await _client
          .from(Tables.event)
          .insert({
            if (clubId.isNotEmpty) 'club_id': clubId,
            'created_by_id': createdById,
            'university_id': universityId,
            'title': title,
            'description': description,
            'status': EventStatus.pendingApproval.value,
            'event_type': eventType.value,
            'start_time': startTime.toUtc().toIso8601String(),
            'end_time': endTime.toUtc().toIso8601String(),
            'venue_id': venueId,
            'venue_name': venueName,
            'is_online': isOnline,
            'online_link': onlineLink,
            'capacity': capacity,
            'requires_check_in': requiresCheckIn,
            if (registrationDeadline != null)
              'registration_deadline': registrationDeadline
                  .toUtc()
                  .toIso8601String(),
            if (categoryName != null && categoryName.isNotEmpty)
              'category_name': categoryName,
            if (agenda != null && agenda.isNotEmpty) 'agenda': agenda,
          })
          .select()
          .single();

      return EventModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> submitForApproval(String eventId) async {
    await _ensureEventClubIsActiveForActions(eventId);
    try {
      await _client
          .from(Tables.event)
          .update({
            'status': EventStatus.pendingApproval.value,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', eventId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> publishEvent(String eventId) async {
    await _ensureEventClubIsActiveForActions(eventId);
    try {
      final row = await _client
          .from(Tables.event)
          .select('start_time, status')
          .eq('id', eventId)
          .single();
      final status = EventStatus.fromString(row['status'] as String? ?? '');
      if (status != EventStatus.approved) {
        throw const ValidationException(
          'Only approved events can be published.',
        );
      }

      final startTime = DateTime.parse(row['start_time'] as String);
      if (_timeUntil(startTime).isNegative) {
        throw const ValidationException(
          'This event has already started. Update the schedule and resubmit for approval.',
        );
      }

      final timing = evaluatePublishTiming(startTime);
      if (timing.shouldBlock) {
        throw ValidationException(
          'Publishing is blocked when an event is less than ${AppConstants.publishBlockBeforeDays} days away. '
          'Please change the date and resubmit for approval.',
        );
      }

      await _client
          .from(Tables.event)
          .update({'status': EventStatus.published.value})
          .eq('id', eventId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    } on AppException {
      rethrow;
    }
  }

  Future<EventModel> updateEvent({
    required String eventId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    EventType? eventType,
    String? venueId,
    bool clearVenueId = false,
    String? venueName,
    bool clearVenueName = false,
    bool? isOnline,
    String? onlineLink,
    bool clearOnlineLink = false,
    int? capacity,
    String? imageUrl,
    bool? requiresCheckIn,
    DateTime? registrationDeadline,
    bool clearRegistrationDeadline = false,
    String? categoryName,
    bool clearCategoryName = false,
    String? agenda,
    bool clearAgenda = false,
  }) async {
    await _ensureEventClubIsActiveForActions(eventId);
    if (startTime != null) {
      _validateEventScheduleWindow(startTime);
    }
    final hasCompleteWindow = startTime != null && endTime != null;
    final willBePhysicalBooking =
        (isOnline == false) && (venueId != null || !clearVenueId);
    if (hasCompleteWindow && willBePhysicalBooking) {
      validatePhysicalVenueBookingWindow(
        startTime: startTime,
        endTime: endTime,
      );
    }
    try {
      final updates = <String, dynamic>{
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (startTime != null)
          'start_time': startTime.toUtc().toIso8601String(),
        if (endTime != null) 'end_time': endTime.toUtc().toIso8601String(),
        if (eventType != null) 'event_type': eventType.value,
        if (clearVenueId)
          'venue_id': null
        else if (venueId != null)
          'venue_id': venueId,
        if (clearVenueName)
          'venue_name': null
        else if (venueName != null)
          'venue_name': venueName,
        if (isOnline != null) 'is_online': isOnline,
        if (clearOnlineLink)
          'online_link': null
        else if (onlineLink != null)
          'online_link': onlineLink,
        if (capacity != null) 'capacity': capacity,
        if (imageUrl != null) 'image_url': imageUrl,
        if (requiresCheckIn != null) 'requires_check_in': requiresCheckIn,
        if (clearRegistrationDeadline)
          'registration_deadline': null
        else if (registrationDeadline != null)
          'registration_deadline': registrationDeadline
              .toUtc()
              .toIso8601String(),
        if (clearCategoryName)
          'category_name': null
        else if (categoryName != null)
          'category_name': categoryName,
        if (clearAgenda)
          'agenda': null
        else if (agenda != null)
          'agenda': agenda,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      final data = await _client
          .from(Tables.event)
          .update(updates)
          .eq('id', eventId)
          .select()
          .single();

      return EventModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  void _validateRescheduledStart(DateTime startTime) {
    final untilStart = _timeUntil(startTime);
    if (untilStart.isNegative) {
      throw const ValidationException(
        'The new event time must be in the future.',
      );
    }
    final maxLead = Duration(days: AppConstants.maxEventAdvanceDays);
    if (untilStart > maxLead) {
      throw ValidationException(
        'Events can only be scheduled up to ${AppConstants.maxEventAdvanceDays} days ahead.',
      );
    }
  }

  void _validateDelayedVenueConflict({
    required bool isOnline,
    required String? venueId,
    String? venueName,
    DateTime? proposedStart,
    DateTime? proposedEnd,
    required List<String> conflictTitles,
  }) {
    final hasPhysicalVenue =
        !isOnline &&
        ((venueId?.trim().isNotEmpty ?? false) ||
            (venueName?.trim().isNotEmpty ?? false));
    if (!hasPhysicalVenue || conflictTitles.isEmpty) return;

    final shownTitles = conflictTitles
        .take(3)
        .map((title) => '• $title')
        .join('\n');
    final remainingCount = conflictTitles.length > 3
        ? conflictTitles.length - 3
        : 0;
    final remainingSuffix = remainingCount > 0
        ? '\n• +$remainingCount more event${remainingCount == 1 ? '' : 's'}'
        : '';
    final proposedWindow = (proposedStart != null && proposedEnd != null)
        ? '\nProposed booking window: '
              '${proposedStart.toLocal().toString().substring(0, 16)} → '
              '${proposedEnd.toLocal().toString().substring(0, 16)}.'
        : '';

    throw ValidationException(
      'Delay not saved. This venue is already booked at the delayed time:\n'
      '$shownTitles$remainingSuffix$proposedWindow\n'
      'Try a different delay duration, or change the event venue.',
    );
  }

  void validateDelayedVenueConflictForTest({
    required bool isOnline,
    String? venueId,
    String? venueName,
    DateTime? proposedStart,
    DateTime? proposedEnd,
    required List<String> conflictTitles,
  }) {
    _validateDelayedVenueConflict(
      isOnline: isOnline,
      venueId: venueId,
      venueName: venueName,
      proposedStart: proposedStart,
      proposedEnd: proposedEnd,
      conflictTitles: conflictTitles,
    );
  }

  /// Shifts an event forward by delayMinutes and marks it delayed (no admin re-approval needed).
  Future<void> delayEvent({
    required String eventId,
    required int delayMinutes,
    required String reason,
    String? newVenueId,
  }) async {
    if (delayMinutes <= 0) {
      throw const ValidationException('Delay must be at least 1 minute.');
    }
    try {
      final row = await _client
          .from(Tables.event)
          .select(
            'club_id, university_id, created_by_id, title, status, start_time, end_time, delay_minutes, venue_id, venue_name, is_online',
          )
          .eq('id', eventId)
          .single();

      final title = row['title'] as String? ?? 'Event';
      final status = EventStatus.fromString(row['status'] as String? ?? '');
      if (!status.canLeaderModify) {
        throw const BusinessRuleException(
          'This event can no longer be modified.',
        );
      }
      final clubId = row['club_id'] as String?;
      final universityId = row['university_id'] as String? ?? '';
      final createdById = row['created_by_id'] as String? ?? '';
      final originalVenueId = row['venue_id'] as String?;
      final originalVenueName = row['venue_name'] as String?;
      final isOnline = row['is_online'] as bool? ?? false;
      final currentStart = DateTime.parse(row['start_time'] as String);
      final currentEnd = DateTime.parse(row['end_time'] as String);
      final existingDelayMins = row['delay_minutes'] as int?;
      final effectiveStart = _effectiveStartForStatus(
        start: currentStart,
        status: status,
        delayMinutes: existingDelayMins,
      );
      if (!DateTime.now().toUtc().isBefore(effectiveStart.toUtc())) {
        throw const BusinessRuleException(
          'This event has already started and can no longer be delayed.',
        );
      }
      final newStart = currentStart.toUtc().add(
        Duration(minutes: delayMinutes),
      );
      final newEnd = currentEnd.toUtc().add(Duration(minutes: delayMinutes));
      _validateRescheduledStart(newStart);

      final checkVenueId = newVenueId ?? originalVenueId;
      final fallbackVenueNameForCheck = _resolveDelayConflictFallbackVenueName(
        originalVenueName: originalVenueName,
        newVenueId: newVenueId,
      );
      final hasVenueIdForCheck = checkVenueId?.trim().isNotEmpty ?? false;
      final hasVenueNameForCheck =
          fallbackVenueNameForCheck?.trim().isNotEmpty ?? false;
      final conflictTitles = hasVenueIdForCheck
          ? await getVenueConflictTitles(
              venueId: checkVenueId!,
              startTime: newStart,
              endTime: newEnd,
              excludeEventId: eventId,
              fallbackVenueName: fallbackVenueNameForCheck,
            )
          : hasVenueNameForCheck
          ? await _getVenueConflictTitlesByVenueName(
              venueName: fallbackVenueNameForCheck!,
              startTime: newStart,
              endTime: newEnd,
              excludeEventId: eventId,
            )
          : const <String>[];
      _validateDelayedVenueConflict(
        isOnline: isOnline,
        venueId: checkVenueId,
        venueName: fallbackVenueNameForCheck,
        proposedStart: newStart,
        proposedEnd: newEnd,
        conflictTitles: conflictTitles,
      );

      // Raw name goes in the DB column; name + building goes in alerts and posts.
      String? newVenueRawName;
      String? newVenueDisplayName;
      if (newVenueId != null) {
        try {
          final venueRow = await _client
              .from(Tables.venues)
              .select('name, building')
              .eq('id', newVenueId)
              .maybeSingle();
          if (venueRow != null) {
            newVenueRawName = venueRow['name'] as String? ?? '';
            final vBuilding = venueRow['building'] as String?;
            newVenueDisplayName = vBuilding != null
                ? '$newVenueRawName · $vBuilding'
                : newVenueRawName;
          }
        } catch (_) {
          // Keep the old venue name if looking up the new one fails.
        }
      }

      final updateMap = <String, dynamic>{
        'status': EventStatus.delayed.value,
        'start_time': newStart.toIso8601String(),
        'end_time': newEnd.toIso8601String(),
        'delay_minutes': delayMinutes,
        'delay_reason': reason,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      if (newVenueId != null) {
        updateMap['venue_id'] = newVenueId;
        if (newVenueRawName != null) updateMap['venue_name'] = newVenueRawName;
      }

      await _client.from(Tables.event).update(updateMap).eq('id', eventId);

      final newVenueName = newVenueDisplayName;

      final fromLabel = currentStart.toLocal().toString().substring(0, 16);
      final toLabel = newStart.toLocal().toString().substring(0, 16);
      final venueChangeSuffix = newVenueName != null
          ? ' Venue changed to $newVenueName.'
          : '';
      final reasonSuffix = reason.isEmpty ? '' : ' Reason: $reason';
      try {
        await NotificationRepository.instance.sendEventNotification(
          eventId: eventId,
          type: NotificationType.eventDelayed,
          title: 'Event Schedule Updated',
          body:
              '"$title" has been moved from $fromLabel to $toLabel.$venueChangeSuffix$reasonSuffix',
        );
      } catch (e) {
        debugPrint('[EventRepository] Delay notification failed: $e');
      }

      if (clubId != null &&
          clubId.isNotEmpty &&
          createdById.isNotEmpty &&
          universityId.isNotEmpty) {
        try {
          final venuePostSuffix = newVenueName != null
              ? ' at $newVenueName'
              : '';
          final postReasonSuffix = reason.isEmpty ? '' : '\nReason: $reason';
          await SocialRepository.instance.createPost(
            clubId: clubId,
            postedById: createdById,
            universityId: universityId,
            postType: PostType.update,
            caption:
                'Schedule update: "$title" has been moved to $toLabel$venuePostSuffix.$postReasonSuffix',
            eventId: eventId,
          );
        } catch (e) {
          debugPrint('[EventRepository] Delay update post failed: $e');
        }
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    } on AppException {
      rethrow;
    }
  }

  /// Cancels an event before it starts and notifies registered attendees (reason is required).
  Future<void> cancelEvent({
    required String eventId,
    required String reason,
  }) async {
    late final String eventTitle;
    late final String? clubId;
    late final String universityId;
    late final String createdById;
    late final EventStatus eventStatus;
    late final DateTime effectiveStart;
    late final List<String> registrantProfileIds;
    try {
      final eventRow = await _client
          .from(Tables.event)
          .select(
            'title, club_id, university_id, created_by_id, status, start_time, delay_minutes',
          )
          .eq('id', eventId)
          .single();
      eventTitle = eventRow['title'] as String? ?? 'Event';
      clubId = eventRow['club_id'] as String?;
      universityId = eventRow['university_id'] as String? ?? '';
      createdById = eventRow['created_by_id'] as String? ?? '';
      eventStatus = EventStatus.fromString(eventRow['status'] as String? ?? '');
      if (!eventStatus.canLeaderModify) {
        throw const BusinessRuleException(
          'This event can no longer be cancelled.',
        );
      }
      final start = DateTime.parse(eventRow['start_time'] as String);
      effectiveStart = _effectiveStartForStatus(
        start: start,
        status: eventStatus,
        delayMinutes: eventRow['delay_minutes'] as int?,
      );
      if (!DateTime.now().toUtc().isBefore(effectiveStart.toUtc())) {
        throw const BusinessRuleException(
          'This event has already started and can no longer be cancelled.',
        );
      }

      final regs = await _client
          .from(Tables.eventRegistrations)
          .select('profile_id')
          .eq('event_id', eventId)
          .inFilter('status', ['registered', 'waitlisted']);

      registrantProfileIds = (regs as List)
          .map((r) => r['profile_id'] as String?)
          .whereType<String>()
          .toList();
    } on AppException {
      rethrow;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    try {
      await _client
          .from(Tables.event)
          .update({
            'status': EventStatus.cancelled.value,
            'cancel_reason': reason,
          })
          .eq('id', eventId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    if (registrantProfileIds.isNotEmpty) {
      try {
        await NotificationRepository.instance.sendEventNotification(
          eventId: eventId,
          type: NotificationType.eventCancelled,
          title: 'Event Cancelled',
          body: '"$eventTitle" has been cancelled. Reason: $reason',
        );
      } catch (e) {
        debugPrint('[EventRepository] Cancel notification failed: $e');
      }
    }

    if (clubId != null &&
        clubId.isNotEmpty &&
        createdById.isNotEmpty &&
        universityId.isNotEmpty) {
      try {
        final reasonSuffix = reason.isEmpty ? '' : '\nReason: $reason';
        await SocialRepository.instance.createPost(
          clubId: clubId,
          postedById: createdById,
          universityId: universityId,
          postType: PostType.update,
          caption: '"$eventTitle" has been cancelled.$reasonSuffix',
          eventId: eventId,
        );
      } catch (e) {
        debugPrint('[EventRepository] Cancel update post failed: $e');
      }
    }
  }

  Future<String> uploadEventImage({
    required String eventId,
    required File file,
  }) async {
    try {
      final ext = file.path.split('.').last.toLowerCase();
      final path = '$eventId/banner.$ext';

      await SupabaseService.storage
          .from(AppConstants.eventImagesBucket)
          .upload(
            path,
            file,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _imageMimeType(ext),
            ),
          );

      final url = SupabaseService.storage
          .from(AppConstants.eventImagesBucket)
          .getPublicUrl(path);

      await _client
          .from(Tables.event)
          .update({'image_url': url})
          .eq('id', eventId);

      return url;
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }
}

String _imageMimeType(String ext) => switch (ext) {
  'jpg' || 'jpeg' => 'image/jpeg',
  'png' => 'image/png',
  'webp' => 'image/webp',
  'heic' => 'image/heic',
  'heif' => 'image/heif',
  'gif' => 'image/gif',
  _ => 'image/jpeg',
};
