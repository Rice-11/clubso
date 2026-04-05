/// Event repository for CLUBSO mobile app.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../notification/models/notification_model.dart';
import '../../notification/repositories/notification_repository.dart';
import '../../social/models/moment_bucket_model.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../models/venue_model.dart';

/// Repository for all event-related Supabase operations.
class EventRepository {
  EventRepository._();
  static final EventRepository instance = EventRepository._();

  SupabaseClient get _client => SupabaseService.client;

  // ─────────────────────────────────────────
  // Discovery
  // ─────────────────────────────────────────

  /// Returns published events for [universityId].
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
          .eq('status', 'published');

      if (clubId != null) query = query.eq('club_id', clubId);
      if (eventType != null) query = query.eq('event_type', eventType.value);
      if (upcomingOnly) {
        // Filter by end_time (not start_time) so ongoing events remain visible.
        query = query.gte(
          'end_time',
          DateTime.now().toUtc().toIso8601String(),
        );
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

      return EventModel.fromJson(data);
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
        await cancelEvent(
          eventId: event['id'] as String,
          reason: reason,
        );
      } catch (e) {
        debugPrint('[EventRepository] massCancelTodayEvents: $e');
      }
    }
  }

  /// Silently auto-completes published events for [clubId] whose end time has
  /// passed. Never throws — intended for fire-and-forget calls.
  Future<void> autoCompleteExpiredClubEvents(String clubId) async {
    try {
      await _client
          .from(Tables.event)
          .update({'status': EventStatus.completed.value})
          .eq('club_id', clubId)
          .eq('status', EventStatus.published.value)
          .lt('end_time', DateTime.now().toUtc().toIso8601String());
    } catch (e) {
      debugPrint('[EventRepository] autoCompleteExpiredClubEvents: $e');
    }
  }

  /// Silently auto-completes all published events for [universityId] whose end
  /// time has passed. Never throws — intended for fire-and-forget calls.
  Future<void> autoCompleteExpiredEvents(String universityId) async {
    try {
      await _client
          .from(Tables.event)
          .update({'status': EventStatus.completed.value})
          .eq('university_id', universityId)
          .eq('status', EventStatus.published.value)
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

    if (event.status != EventStatus.published) {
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
          .select('event_id, event:event(id, start_time, title, delay_minutes)')
          .eq('id', registrationId)
          .single();

      eventId = regData['event_id'] as String;
      final eventRow = regData['event'] as Map<String, dynamic>?;
      eventTitle = eventRow?['title'] as String?;

      // Block cancellation after the effective start (factoring in any delay).
      final startTimeStr = eventRow?['start_time'] as String?;
      if (startTimeStr != null) {
        var effectiveStart = DateTime.parse(startTimeStr);
        final delayMins = eventRow?['delay_minutes'] as int?;
        if (delayMins != null) {
          effectiveStart = effectiveStart.add(Duration(minutes: delayMins));
        }
        if (DateTime.now().toUtc().isAfter(effectiveStart.toUtc())) {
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
  /// [startTime]–[endTime] (with a 15-minute buffer on each side).
  Future<List<String>> getVenueConflictTitles({
    required String venueId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    const bufferMins = 15;
    final bufStart = startTime.toUtc().subtract(
      const Duration(minutes: bufferMins),
    );
    final bufEnd = endTime.toUtc().add(const Duration(minutes: bufferMins));
    try {
      final data = await _client
          .from(Tables.event)
          .select('title')
          .eq('venue_id', venueId)
          .inFilter('status', [
            'pending_approval',
            'approved',
            'published',
            'delayed',
          ])
          .lt('start_time', bufEnd.toIso8601String())
          .gt('end_time', bufStart.toIso8601String());
      return (data as List).map((e) => e['title'] as String).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Create / Edit event
  // ─────────────────────────────────────────

  /// Creates a new event in draft status.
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
    try {
      final data = await _client
          .from(Tables.event)
          .insert({
            if (clubId.isNotEmpty) 'club_id': clubId,
            'created_by_id': createdById,
            'university_id': universityId,
            'title': title,
            'description': description,
            'status': EventStatus.draft.value,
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
              'registration_deadline':
                  registrationDeadline.toUtc().toIso8601String(),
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
    try {
      await _client
          .from(Tables.event)
          .update({'status': EventStatus.pendingApproval.value})
          .eq('id', eventId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Publishes an approved event (sets status to published).
  Future<void> publishEvent(String eventId) async {
    try {
      await _client
          .from(Tables.event)
          .update({'status': EventStatus.published.value})
          .eq('id', eventId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Updates event details. Only valid for draft/approved events.
  Future<EventModel> updateEvent({
    required String eventId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? venueId,
    String? venueName,
    bool? isOnline,
    String? onlineLink,
    int? capacity,
    String? imageUrl,
  }) async {
    try {
      final updates = <String, dynamic>{
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (startTime != null)
          'start_time': startTime.toUtc().toIso8601String(),
        if (endTime != null) 'end_time': endTime.toUtc().toIso8601String(),
        if (venueId != null) 'venue_id': venueId,
        if (venueName != null) 'venue_name': venueName,
        if (isOnline != null) 'is_online': isOnline,
        if (onlineLink != null) 'online_link': onlineLink,
        if (capacity != null) 'capacity': capacity,
        if (imageUrl != null) 'image_url': imageUrl,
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

  /// Declares a delay for an event.
  ///
  /// Sets status back to [EventStatus.pendingApproval] so the admin must
  /// re-approve the updated schedule before it goes live again. The delay
  /// data (minutes + reason) is stored immediately so the admin queue can
  /// show context. Once the admin approves, status returns to [EventStatus.approved]
  /// and the event displays with a "Delayed" badge in the club's Event Management screen.
  Future<void> delayEvent({
    required String eventId,
    required int delayMinutes,
    required String reason,
  }) async {
    try {
      await _client
          .from(Tables.event)
          .update({
            'status': EventStatus.pendingApproval.value,
            'delay_minutes': delayMinutes,
            'delay_reason': reason,
          })
          .eq('id', eventId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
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
    // Fetch event title and all active registrant profile IDs in one pass.
    late final String eventTitle;
    late final List<String> registrantProfileIds;
    try {
      final eventRow = await _client
          .from(Tables.event)
          .select('title')
          .eq('id', eventId)
          .single();
      eventTitle = eventRow['title'] as String? ?? 'Event';

      final regs = await _client
          .from(Tables.eventRegistrations)
          .select('profile_id')
          .eq('event_id', eventId)
          .inFilter('status', ['registered', 'waitlisted']);

      registrantProfileIds = (regs as List)
          .map((r) => r['profile_id'] as String?)
          .whereType<String>()
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // Persist the cancellation.
    try {
      await _client.from(Tables.event).update({
        'status': EventStatus.cancelled.value,
        'cancel_reason': reason,
      }).eq('id', eventId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    // Notify every active registrant (best-effort — failure is non-fatal).
    for (final profileId in registrantProfileIds) {
      try {
        await NotificationRepository.instance.sendNotification(
          recipientProfileId: profileId,
          type: NotificationType.eventCancelled,
          title: 'Event Cancelled',
          body: '"$eventTitle" has been cancelled. Reason: $reason',
          referenceId: eventId,
          referenceType: 'event',
        );
      } catch (e) {
        debugPrint('[EventRepository] Cancel notification failed: $e');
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
      final ext = file.path.split('.').last;
      final path = '$eventId/banner.$ext';

      await SupabaseService.storage
          .from(AppConstants.eventImagesBucket)
          .upload(path, file, fileOptions: const FileOptions(upsert: true));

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
            'dispute_resolved_at':
                DateTime.now().toUtc().toIso8601String(),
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
      return data != null ? MomentBucketModel.fromJson(data as Map<String, dynamic>) : null;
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
      final ext = file.path.split('.').last;
      final path =
          '$momentBucketId/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await SupabaseService.storage
          .from(AppConstants.momentsBucket)
          .upload(path, file);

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
