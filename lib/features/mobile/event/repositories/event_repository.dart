/// Event repository for CLUBSO mobile app.
library;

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

/// Repository for all event-related Supabase operations.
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

  // ─────────────────────────────────────────
  // Discovery
  // ─────────────────────────────────────────

  /// Returns published/delayed events for [universityId].
  ///
  /// Optionally filter by [clubId] or [eventType].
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
        // Filter by end_time (not start_time) so ongoing events remain visible.
        query = query.gte('end_time', DateTime.now().toUtc().toIso8601String());
      }

      final data = await query.order('start_time');
      return (data as List).map((e) => EventModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns a single event by [eventId].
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

  /// Returns events created by clubs where [profileId] is a leader.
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

  /// Marks [eventId] as completed, then marks all registrants who did not
  /// check in as [RegistrationStatus.missing].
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
    // Best-effort — failure is non-fatal.
    markMissingAttendees(eventId).ignore();
  }

  /// Bulk-marks registered/waitlisted attendees who never checked in as
  /// [RegistrationStatus.missing]. Called after event completion.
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

  /// Admin: cancels ALL published/approved events on [date] for [universityId]
  /// and notifies every active registrant with [reason].
  Future<void> massCancelTodayEvents({
    required String universityId,
    required DateTime date,
    required String reason,
  }) async {
    final dayStart = DateTime.utc(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    // Fetch all events for the day.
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

  /// Silently auto-completes published/delayed events for [clubId] whose end
  /// time has passed. Never throws — intended for fire-and-forget calls.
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

  /// Silently auto-completes all published/delayed events for [universityId]
  /// whose end time has passed. Never throws — intended for fire-and-forget
  /// calls.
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

  // ─────────────────────────────────────────
  // My Events (registered)
  // ─────────────────────────────────────────

  /// Returns events the student [profileId] has registered for.
  Future<List<EventRegistrationModel>> getMyRegistrations(
    String profileId,
  ) async {
    try {
      final data = await _client
          .from(Tables.eventRegistrations)
          .select('''
            *,
            event:event(
              id, title, start_time, end_time, status, event_type,
              venue_name, is_online, image_url,
              club:club(id, name, logo_url)
            )
            ''')
          .eq('profile_id', profileId)
          .order('registered_at', ascending: false);

      return (data as List)
          .map((e) => EventRegistrationModel.fromJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Resolves a university-issued student ID number (e.g. "22WMR13405") to
  /// the internal profile UUID. Returns null if not found.
  Future<String?> getProfileIdByStudentNumber(String studentIdNumber) async {
    try {
      final data = await _client
          .from(Tables.student)
          .select('profile_id')
          .eq('student_id_number', studentIdNumber)
          .maybeSingle();
      return data?['profile_id'] as String?;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns the registration for [profileId] in [eventId], or null.
  Future<EventRegistrationModel?> getMyRegistration({
    required String eventId,
    required String profileId,
  }) async {
    try {
      final data = await _client
          .from(Tables.eventRegistrations)
          .select()
          .eq('event_id', eventId)
          .eq('profile_id', profileId)
          .maybeSingle();

      if (data == null) return null;
      return EventRegistrationModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Registration
  // ─────────────────────────────────────────

  /// Registers [profileId] for [eventId].
  ///
  /// Adds to waitlist if event is at capacity.
  Future<EventRegistrationModel> registerForEvent({
    required String eventId,
    required String profileId,
  }) async {
    final event = await getEvent(eventId);

    if (event.status != EventStatus.published &&
        event.status != EventStatus.delayed) {
      throw BusinessRuleException.registrationClosed();
    }
    if (event.hasEnded) {
      throw const BusinessRuleException(
        'Registration is closed — this event has already ended.',
      );
    }
    if (!event.isRegistrationOpen) {
      throw const BusinessRuleException(
        'Registration for this event has closed.',
      );
    }

    // Check existing registration
    final existing = await getMyRegistration(
      eventId: eventId,
      profileId: profileId,
    );
    if (existing != null && existing.status != RegistrationStatus.cancelled) {
      throw BusinessRuleException('You are already registered for this event');
    }

    final isAtCapacity = event.registeredCount >= event.capacity;

    // Look up the student row ID (UUID) for this profile
    String? studentUuid;
    try {
      final studentRow = await _client
          .from(Tables.student)
          .select('id')
          .eq('profile_id', profileId)
          .maybeSingle();
      studentUuid = studentRow?['id'] as String?;
    } on PostgrestException {
      // Non-fatal — student_id will just be null
    }

    // Compute waitlist position if needed
    int? waitlistPosition;
    if (isAtCapacity) {
      final countResult = await _client
          .from(Tables.eventRegistrations)
          .select('id')
          .eq('event_id', eventId)
          .eq('status', 'waitlisted')
          .count();
      waitlistPosition = countResult.count + 1;
    }

    try {
      final data = await _client
          .from(Tables.eventRegistrations)
          .insert({
            'event_id': eventId,
            'profile_id': profileId,
            if (studentUuid != null) 'student_id': studentUuid,
            'status': isAtCapacity ? 'waitlisted' : 'registered',
            'registered_at': DateTime.now().toUtc().toIso8601String(),
            if (waitlistPosition != null) 'waitlist_position': waitlistPosition,
          })
          .select()
          .single();

      return EventRegistrationModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Cancels the registration with [registrationId].
  ///
  /// Blocks cancellation if the event has already started (rule E4).
  /// After cancellation, auto-promotes the next waitlisted registrant (if any)
  /// and sends them a [NotificationType.waitlistPromotion] notification.
  Future<void> cancelRegistration(String registrationId) async {
    // Fetch registration + event data to validate and get context.
    late final String eventId;
    late final String? eventTitle;
    try {
      final regData = await _client
          .from(Tables.eventRegistrations)
          .select(
            'event_id, event:event(id, start_time, title, delay_minutes, status)',
          )
          .eq('id', registrationId)
          .single();

      eventId = regData['event_id'] as String;
      final eventRow = regData['event'] as Map<String, dynamic>?;
      eventTitle = eventRow?['title'] as String?;

      // Block cancellation after the effective start (factoring in any delay).
      final startTimeStr = eventRow?['start_time'] as String?;
      if (startTimeStr != null) {
        var effectiveStart = DateTime.parse(startTimeStr);
        final status = EventStatus.fromString(
          eventRow?['status'] as String? ?? '',
        );
        final delayMins = eventRow?['delay_minutes'] as int?;
        effectiveStart = _effectiveStartForStatus(
          start: effectiveStart,
          status: status,
          delayMinutes: delayMins,
        );
        if (!DateTime.now().toUtc().isBefore(effectiveStart.toUtc())) {
          throw const BusinessRuleException(
            'You cannot cancel your registration after the event has started.',
          );
        }
      }
    } on BusinessRuleException {
      rethrow;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // Cancel the registration.
    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({'status': 'cancelled'})
          .eq('id', registrationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // Auto-promote the next person on the waitlist.
    try {
      final waitlisted = await _client
          .from(Tables.eventRegistrations)
          .select('id, profile_id')
          .eq('event_id', eventId)
          .eq('status', 'waitlisted')
          .order('waitlist_position')
          .limit(1);

      if (waitlisted.isEmpty) return;

      final next = waitlisted.first;
      final nextRegId = next['id'] as String;
      final nextProfileId = next['profile_id'] as String;

      // Promote to registered.
      await _client
          .from(Tables.eventRegistrations)
          .update({'status': 'registered', 'waitlist_position': null})
          .eq('id', nextRegId);

      // Renumber remaining waitlisted positions sequentially.
      final remaining = await _client
          .from(Tables.eventRegistrations)
          .select('id')
          .eq('event_id', eventId)
          .eq('status', 'waitlisted')
          .order('waitlist_position');

      for (var i = 0; i < remaining.length; i++) {
        await _client
            .from(Tables.eventRegistrations)
            .update({'waitlist_position': i + 1})
            .eq('id', remaining[i]['id'] as String);
      }

      // Notify the promoted student (best-effort — never blocks the cancel).
      await NotificationRepository.instance.sendNotification(
        recipientProfileId: nextProfileId,
        type: NotificationType.waitlistPromotion,
        title: 'You\'re off the waitlist!',
        body:
            'A spot opened up in "${eventTitle ?? 'an event'}". '
            'You\'re now registered.',
        referenceId: eventId,
        referenceType: 'event',
      );
    } catch (e) {
      // Waitlist promotion / notification failure is non-fatal.
      // The cancellation itself already succeeded.
      debugPrint('[EventRepository] Waitlist promotion error: $e');
    }
  }

  // ─────────────────────────────────────────
  // Check-in (QR scan)
  // ─────────────────────────────────────────

  /// Records check-in for [registrationId].
  ///
  /// Validates the check-in window using the same bounds as
  /// [EventModel.isWithinCheckInWindow]: [startTime - windowMins] to
  /// [endTime + windowMins]. Defaults to [AppConstants.checkInBufferBefore]
  /// minutes on each side when no per-event override is supplied.
  Future<void> checkIn({
    required String registrationId,
    required DateTime eventStart,
    required DateTime eventEnd,
    int checkInWindowMins = AppConstants.checkInBufferBefore,
  }) async {
    final now = DateTime.now().toUtc();
    // Opens [checkInWindowMins] before start; closes exactly at event end.
    final windowStart = eventStart.subtract(
      Duration(minutes: checkInWindowMins),
    );
    final windowEnd = eventEnd; // no post-event grace period

    if (now.isBefore(windowStart) || now.isAfter(windowEnd)) {
      throw BusinessRuleException(
        'Check-in is only available from $checkInWindowMins minutes '
        'before the event starts until the event ends.',
      );
    }

    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({
            'status': 'attended',
            'checked_in_at': now.toIso8601String(),
          })
          .eq('id', registrationId);
      try {
        await BadgeAutomationService.instance.onAttendanceMarked(
          registrationId: registrationId,
        );
      } on AppException catch (e) {
        debugPrint('[EventRepository] checkIn badge automation: $e');
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// DEV ONLY: Force check-in bypassing the time window restriction.
  Future<void> devForceCheckIn(String registrationId) async {
    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({
            'status': 'attended',
            'checked_in_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', registrationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Manually marks presence for a volunteer event (leader/volunteer action).
  Future<void> markPresence({required String registrationId}) async {
    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({
            'status': 'attended',
            'checked_in_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', registrationId);
      try {
        await BadgeAutomationService.instance.onAttendanceMarked(
          registrationId: registrationId,
        );
      } on AppException catch (e) {
        debugPrint('[EventRepository] markPresence badge automation: $e');
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Waitlist (public — name + position only)
  // ─────────────────────────────────────────

  /// Returns the waitlisted registrations for [eventId] ordered by position.
  ///
  /// Used by students to see who is ahead of them and how long the queue is.
  Future<List<EventRegistrationModel>> getEventWaitlist(String eventId) async {
    try {
      final data = await _client
          .from(Tables.eventRegistrations)
          .select('''
            *,
            profile:profile(id, full_name, avatar_url)
            ''')
          .eq('event_id', eventId)
          .eq('status', 'waitlisted')
          .order('waitlist_position');

      return (data as List)
          .map((e) => EventRegistrationModel.fromJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Event registrations list (leader)
  // ─────────────────────────────────────────

  /// Returns all registrations for [eventId] (leader view).
  Future<List<EventRegistrationModel>> getEventRegistrations(
    String eventId,
  ) async {
    try {
      final data = await _client
          .from(Tables.eventRegistrations)
          .select('''
            *,
            profile:profile(id, full_name, avatar_url, email),
            student:student(student_id_number, faculty)
            ''')
          .eq('event_id', eventId)
          .order('registered_at');

      return (data as List)
          .map((e) => EventRegistrationModel.fromJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Create / Edit event
  // ─────────────────────────────────────────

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

  /// Returns whether publishing should be warned/blocked based on lead time.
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

  // ─────────────────────────────────────────
  // Venues
  // ─────────────────────────────────────────

  /// Returns all available venues for [universityId].
  Future<List<VenueModel>> getVenues(String universityId) async {
    try {
      final data = await _client
          .from(Tables.venues)
          .select()
          .eq('uni_id', universityId)
          .eq('is_available', true)
          .order('building')
          .order('name');
      return (data as List).map((v) => VenueModel.fromJson(v)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns the titles of events that conflict with [venueId] during
  /// [startTime]–[endTime].
  ///
  /// Conflict semantics:
  /// - Real interval overlap only (no extra buffer).
  /// - Back-to-back slots are allowed (`end == next start` is not a conflict).
  Future<List<String>> getVenueConflictTitles({
    required String venueId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeEventId,
    String? fallbackVenueName,
  }) async {
    const activeStatuses = [
      'pending_approval',
      'approved',
      'published',
      'delayed',
    ];
    final normalizedExcludeEventId =
        (excludeEventId != null && excludeEventId.trim().isNotEmpty)
        ? excludeEventId.trim()
        : null;
    final overlapStart = startTime.toUtc();
    final overlapEnd = endTime.toUtc();
    try {
      final titles = <String>{};

      // Primary match: canonical venue_id.
      var byIdQuery = _client
          .from(Tables.event)
          .select('title')
          .eq('venue_id', venueId)
          .inFilter('status', activeStatuses)
          .eq('is_online', false)
          .lt('start_time', overlapEnd.toIso8601String())
          .gt('end_time', overlapStart.toIso8601String());
      if (normalizedExcludeEventId != null) {
        byIdQuery = byIdQuery.neq('id', normalizedExcludeEventId);
      }
      final byId = await byIdQuery;
      titles.addAll((byId as List).map((e) => e['title'] as String));

      // Fallback match: venue_name overlap catches legacy rows and
      // manually-adjusted rows where venue_id may be inconsistent.
      final venueRow = await _client
          .from(Tables.venues)
          .select('name, building, room')
          .eq('id', venueId)
          .maybeSingle();
      final nameCandidates = <String>{
        ..._buildVenueNameCandidates(venueRow),
        ..._buildVenueNameCandidatesFromRaw(fallbackVenueName),
      };
      if (nameCandidates.isNotEmpty) {
        for (final candidate in nameCandidates) {
          final pattern = '%$candidate%';
          var byNameQuery = _client
              .from(Tables.event)
              .select('title')
              .ilike('venue_name', pattern)
              .inFilter('status', activeStatuses)
              .eq('is_online', false)
              .lt('start_time', overlapEnd.toIso8601String())
              .gt('end_time', overlapStart.toIso8601String());
          if (normalizedExcludeEventId != null) {
            byNameQuery = byNameQuery.neq('id', normalizedExcludeEventId);
          }
          final byName = await byNameQuery;
          titles.addAll((byName as List).map((e) => e['title'] as String));
        }
      }

      final sortedTitles = titles.toList()..sort();
      return sortedTitles;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<String>> _getVenueConflictTitlesByVenueName({
    required String venueName,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeEventId,
  }) async {
    const activeStatuses = [
      'pending_approval',
      'approved',
      'published',
      'delayed',
    ];
    final normalizedExcludeEventId =
        (excludeEventId != null && excludeEventId.trim().isNotEmpty)
        ? excludeEventId.trim()
        : null;
    final overlapStart = startTime.toUtc();
    final overlapEnd = endTime.toUtc();

    try {
      final candidates = _buildVenueNameCandidatesFromRaw(venueName);
      if (candidates.isEmpty) return const [];

      final titles = <String>{};
      for (final candidate in candidates) {
        final pattern = '%$candidate%';
        var query = _client
            .from(Tables.event)
            .select('title')
            .ilike('venue_name', pattern)
            .inFilter('status', activeStatuses)
            .eq('is_online', false)
            .lt('start_time', overlapEnd.toIso8601String())
            .gt('end_time', overlapStart.toIso8601String());
        if (normalizedExcludeEventId != null) {
          query = query.neq('id', normalizedExcludeEventId);
        }
        final rows = await query;
        titles.addAll((rows as List).map((e) => e['title'] as String));
      }

      final sortedTitles = titles.toList()..sort();
      return sortedTitles;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns the fixed room-booking window in UTC for [date] (local day).
  ///
  /// CLUBSO physical venue bookings are checked within 10:00–18:00.
  ({DateTime windowStartUtc, DateTime windowEndUtc}) buildRoomWindowUtcRange(
    DateTime date,
  ) {
    final localStart = DateTime(
      date.year,
      date.month,
      date.day,
      AppConstants.roomBookingStartHour,
    );
    final localEnd = DateTime(
      date.year,
      date.month,
      date.day,
      AppConstants.roomBookingEndHour,
    );
    return (windowStartUtc: localStart.toUtc(), windowEndUtc: localEnd.toUtc());
  }

  /// Returns all occupied venue events for a university on [date], constrained
  /// to the fixed room-booking window (10:00–18:00).
  Future<List<EventModel>> getOccupiedVenueEvents({
    required String universityId,
    required DateTime date,
  }) async {
    final window = buildRoomWindowUtcRange(date);
    const activeStatuses = [
      'pending_approval',
      'approved',
      'published',
      'delayed',
    ];
    try {
      final data = await _client
          .from(Tables.event)
          .select('''
            *,
            club:club(id, name, logo_url)
            ''')
          .eq('university_id', universityId)
          .inFilter('status', activeStatuses)
          .eq('is_online', false)
          .lt('start_time', window.windowEndUtc.toIso8601String())
          .gt('end_time', window.windowStartUtc.toIso8601String())
          .order('start_time');

      final events = (data as List).map((e) => EventModel.fromJson(e)).toList();
      final occupiedEvents = events.where(_isPhysicalVenueAssigned).toList();
      if (occupiedEvents.isEmpty) return const [];

      // Resolve venue labels for legacy rows where venue_id exists but
      // venue_name was never populated.
      final venueIds = occupiedEvents.map((e) => e.venueId).whereType<String>();
      final uniqueVenueIds = venueIds.toSet().toList();
      final resolvedNamesById = <String, String>{};
      if (uniqueVenueIds.isNotEmpty) {
        final venueRows = await _client
            .from(Tables.venues)
            .select('id, name, building')
            .inFilter('id', uniqueVenueIds);
        for (final row in (venueRows as List)) {
          final id = row['id'] as String?;
          final name = (row['name'] as String?)?.trim();
          final building = (row['building'] as String?)?.trim();
          if (id == null || name == null || name.isEmpty) continue;
          resolvedNamesById[id] = (building != null && building.isNotEmpty)
              ? '$name · $building'
              : name;
        }
      }

      return occupiedEvents.map((event) {
        final hasVenueName = (event.venueName?.trim().isNotEmpty ?? false);
        if (hasVenueName || event.venueId == null) return event;
        final resolved = resolvedNamesById[event.venueId!];
        if (resolved == null || resolved.isEmpty) return event;
        return event.copyWith(venueName: resolved);
      }).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  bool _isPhysicalVenueAssigned(EventModel event) {
    final hasVenueId = event.venueId?.trim().isNotEmpty ?? false;
    final hasVenueName = event.venueName?.trim().isNotEmpty ?? false;
    return !event.isOnline && (hasVenueId || hasVenueName);
  }

  Set<String> _buildVenueNameCandidates(Map<String, dynamic>? venueRow) {
    if (venueRow == null) return const {};

    final baseName = (venueRow['name'] as String?)?.trim();
    if (baseName == null || baseName.isEmpty) return const {};
    final building = (venueRow['building'] as String?)?.trim();
    final room = (venueRow['room'] as String?)?.trim();

    final candidates = <String>{};
    final hasRoom = room != null && room.isNotEmpty;
    final roomLower = room?.toLowerCase();
    final roomAlreadyInBase =
        roomLower != null && baseName.toLowerCase().contains(roomLower);

    // Avoid broad base-name matches (e.g. "Badminton Court") when a separate
    // room identifier exists (e.g. room "1"), because that would incorrectly
    // match sibling rooms.
    if (!hasRoom || roomAlreadyInBase) {
      candidates.add(baseName);
    }

    String? baseWithRoom;
    if (hasRoom && !roomAlreadyInBase) {
      baseWithRoom = '$baseName $room';
      candidates.add(baseWithRoom);
    }

    if (building != null && building.isNotEmpty) {
      final bases = <String>{
        if (!hasRoom || roomAlreadyInBase) baseName,
        if (baseWithRoom != null) baseWithRoom,
      };
      for (final b in bases) {
        candidates.add('$b · $building');
        candidates.add('$b, $building');
        candidates.add('$b $building');
      }
    }

    return candidates;
  }

  Set<String> _buildVenueNameCandidatesFromRaw(String? venueName) {
    final raw = venueName?.trim();
    if (raw == null || raw.isEmpty) return const {};

    final candidates = <String>{raw};
    if (raw.contains('·')) {
      final left = raw.split('·').first.trim();
      if (left.isNotEmpty) candidates.add(left);
    }
    if (raw.contains(',')) {
      final left = raw.split(',').first.trim();
      if (left.isNotEmpty) candidates.add(left);
    }
    return candidates;
  }

  String? _resolveDelayConflictFallbackVenueName({
    required String? originalVenueName,
    required String? newVenueId,
  }) {
    final hasVenueOverride = newVenueId?.trim().isNotEmpty ?? false;
    if (hasVenueOverride) return null;
    final normalized = originalVenueName?.trim();
    if (normalized == null || normalized.isEmpty) return null;
    return normalized;
  }

  /// Test hook for fallback venue-name resolution during delay conflict checks.
  String? resolveDelayConflictFallbackVenueNameForTest({
    String? originalVenueName,
    String? newVenueId,
  }) {
    return _resolveDelayConflictFallbackVenueName(
      originalVenueName: originalVenueName,
      newVenueId: newVenueId,
    );
  }

  /// Test hook for candidate generation from canonical venue rows.
  Set<String> buildVenueNameCandidatesForTest(Map<String, dynamic>? venueRow) {
    return _buildVenueNameCandidates(venueRow);
  }

  /// Enforces physical room booking rules:
  /// - The event must have a positive duration.
  /// - Start must be within/after 10:00 local time.
  /// - End must be within/before 18:00 local time.
  void validatePhysicalVenueBookingWindow({
    required DateTime startTime,
    required DateTime endTime,
  }) {
    if (!endTime.isAfter(startTime)) {
      throw const ValidationException(
        'Event end time must be after start time.',
      );
    }

    final startLocal = startTime.toLocal();
    final endLocal = endTime.toLocal();
    final startsBeforeOpen =
        startLocal.hour < AppConstants.roomBookingStartHour;
    final endsAfterClose =
        endLocal.hour > AppConstants.roomBookingEndHour ||
        (endLocal.hour == AppConstants.roomBookingEndHour &&
            endLocal.minute > 0);

    if (startsBeforeOpen || endsAfterClose) {
      throw ValidationException(
        'Room bookings must stay within '
        '${AppConstants.roomBookingStartHour.toString().padLeft(2, '0')}:00'
        '–${AppConstants.roomBookingEndHour.toString().padLeft(2, '0')}:00.',
      );
    }
  }

  // ─────────────────────────────────────────
  // Create / Edit event
  // ─────────────────────────────────────────

  /// Creates a new event and immediately submits it for admin approval.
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

  /// Submits a draft event for admin approval (sets status to pendingApproval).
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

  /// Publishes an approved event (sets status to published).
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

  /// Updates event details. Only valid for draft/approved events.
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

  // ─────────────────────────────────────────
  // Event lifecycle (leader)
  // ─────────────────────────────────────────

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

  /// Test hook for delay-time venue conflict validation.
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

  /// Declares a delay for an event by shifting the schedule forward.
  ///
  /// Immediately updates [start_time] and [end_time] by [delayMinutes] and
  /// sets status to [EventStatus.delayed]. No admin re-approval is needed.
  /// [delay_minutes] and [delay_reason] are kept on the row for badge display
  /// and audit purposes.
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

      // Use the override venue for conflict checking when provided.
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

      // Resolve new venue name before the DB write so we can store it.
      String? newVenueRawName; // stored in venue_name column
      String? newVenueDisplayName; // used in notifications / social post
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
          // Non-fatal — venue_name stays unchanged if lookup fails.
        }
      }

      // Build the DB update, including venue fields when changed.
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

      // Alias used below in notification/post copy.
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

  /// Cancels an event and notifies all active registrants.
  ///
  /// [reason] is required (spec E15) and stored on the event row so it is
  /// visible to admins and can be included in notification bodies.
  Future<void> cancelEvent({
    required String eventId,
    required String reason,
  }) async {
    // Fetch event details and all active registrant profile IDs in one pass.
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

    // Persist the cancellation.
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

    // Notify every active registrant (best-effort — failure is non-fatal).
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

    // Post a feed update so followers see the cancellation (best-effort).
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

  // ─────────────────────────────────────────
  // Event image upload
  // ─────────────────────────────────────────

  /// Uploads an event banner image and updates the event row.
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

  // ─────────────────────────────────────────
  // Check-in dispute + moderation
  // ─────────────────────────────────────────

  /// Deletes every moment photo uploaded by [uploadedById] in the bucket
  /// belonging to [eventId]. Returns the number of photos removed.
  ///
  /// Storage cleanup is best-effort (non-fatal if it fails).
  Future<int> deleteUserMomentsForEvent({
    required String eventId,
    required String uploadedById,
  }) async {
    // 1. Resolve the bucket for this event.
    final bucketRow = await getMomentBucket(eventId);
    if (bucketRow == null) return 0;
    final bucketId = bucketRow.id;

    // 2. Fetch the photos we are about to delete (need URLs for storage cleanup).
    final List<dynamic> photos;
    try {
      photos = await _client
          .from(Tables.momentPhotos)
          .select('id, photo_url')
          .eq('moment_bucket_id', bucketId)
          .eq('uploaded_by_id', uploadedById);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    if (photos.isEmpty) return 0;

    // 3. Delete the DB rows.
    try {
      await _client
          .from(Tables.momentPhotos)
          .delete()
          .eq('moment_bucket_id', bucketId)
          .eq('uploaded_by_id', uploadedById);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // 4. Best-effort storage cleanup.
    final marker = '/${AppConstants.momentsBucket}/';
    final paths = photos
        .map((p) {
          final url = p['photo_url'] as String? ?? '';
          return url.contains(marker) ? url.split(marker).last : null;
        })
        .whereType<String>()
        .toList();

    if (paths.isNotEmpty) {
      try {
        await SupabaseService.storage
            .from(AppConstants.momentsBucket)
            .remove(paths);
      } catch (_) {}
    }

    return photos.length;
  }

  // ─────────────────────────────────────────
  // Check-in dispute
  // ─────────────────────────────────────────

  /// Flags [registrationId] as disputed by the student.
  ///
  /// The check-in status stays as [RegistrationStatus.attended] — the dispute
  /// is a separate flag that leaders and admins can review independently.
  Future<void> disputeCheckIn({
    required String registrationId,
    required String reason,
  }) async {
    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({
            'is_disputed': true,
            'dispute_reason': reason,
            'disputed_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', registrationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Clears the dispute flag on [registrationId].
  ///
  /// Call this after a leader has reviewed and acted on a dispute — either
  /// after deleting the student's photos or dismissing without action.
  Future<void> resolveDispute({required String registrationId}) async {
    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({
            'dispute_resolved_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', registrationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Moment Bucket
  // ─────────────────────────────────────────

  /// Returns the moment bucket for [eventId], or null if not created.
  Future<MomentBucketModel?> getMomentBucket(String eventId) async {
    try {
      final data = await _client
          .from(Tables.momentBucket)
          .select('''
            *,
            photos:moment_photos(
              *,
              uploader:profile!uploaded_by_id(id, full_name, avatar_url)
            )
            ''')
          .eq('event_id', eventId)
          .maybeSingle();
      return data != null
          ? MomentBucketModel.fromJson(data as Map<String, dynamic>)
          : null;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Enables or disables a moment bucket.
  Future<void> toggleMomentBucket(String bucketId, bool isEnabled) async {
    try {
      await _client
          .from(Tables.momentBucket)
          .update({'is_enabled': isEnabled})
          .eq('id', bucketId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Creates a moment bucket for [eventId].
  Future<void> createMomentBucket({
    required String eventId,
    required String createdById,
  }) async {
    try {
      await _client.from(Tables.momentBucket).insert({
        'event_id': eventId,
        'created_by_id': createdById,
        'is_enabled': true,
      });
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Uploads a photo to a moment bucket.
  Future<void> uploadMoment({
    required String momentBucketId,
    required String uploadedById,
    required File file,
  }) async {
    try {
      final ext = file.path.split('.').last.toLowerCase();
      final path =
          '$momentBucketId/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await SupabaseService.storage
          .from(AppConstants.momentsBucket)
          .upload(
            path,
            file,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _imageMimeType(ext),
            ),
          );

      final url = SupabaseService.storage
          .from(AppConstants.momentsBucket)
          .getPublicUrl(path);

      await _client.from(Tables.momentPhotos).insert({
        'moment_bucket_id': momentBucketId,
        'uploaded_by_id': uploadedById,
        'photo_url': url,
        'is_approved': true,
      });
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns how many photos [uploadedById] has in [momentBucketId].
  Future<int> getUserMomentCount({
    required String momentBucketId,
    required String uploadedById,
  }) async {
    try {
      final result = await _client
          .from(Tables.momentPhotos)
          .select('id')
          .eq('moment_bucket_id', momentBucketId)
          .eq('uploaded_by_id', uploadedById)
          .count();
      return result.count;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Deletes a moment photo by [photoId].
  ///
  /// Removes the row from [Tables.momentPhotos] and attempts to delete
  /// the file from Storage using the path derived from [photoUrl].
  Future<void> deleteMoment({
    required String photoId,
    required String photoUrl,
  }) async {
    // Derive the storage path from the public URL.
    // URL format: .../storage/v1/object/public/moments/<path>
    final marker = '/${AppConstants.momentsBucket}/';
    final storagePath = photoUrl.contains(marker)
        ? photoUrl.split(marker).last
        : null;

    try {
      await _client.from(Tables.momentPhotos).delete().eq('id', photoId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // Best-effort storage cleanup — non-fatal if it fails.
    if (storagePath != null) {
      try {
        await SupabaseService.storage.from(AppConstants.momentsBucket).remove([
          storagePath,
        ]);
      } catch (_) {}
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
