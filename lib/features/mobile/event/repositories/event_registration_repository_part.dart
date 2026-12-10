part of 'event_repository.dart';

extension EventRegistrationRepositoryPart on EventRepository {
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

  /// Looks up a profile ID from a student ID number (like "22WMR13405").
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

    final existing = await getMyRegistration(
      eventId: eventId,
      profileId: profileId,
    );
    if (existing != null && existing.status != RegistrationStatus.cancelled) {
      throw BusinessRuleException('You are already registered for this event');
    }

    final isAtCapacity = event.registeredCount >= event.capacity;

    String? studentUuid;
    try {
      final studentRow = await _client
          .from(Tables.student)
          .select('id')
          .eq('profile_id', profileId)
          .maybeSingle();
      studentUuid = studentRow?['id'] as String?;
    } on PostgrestException {
      // Optional link — continue even if no student row exists.
    }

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

  /// Cancels a registration, moves the next waitlisted person up, and notifies them.
  Future<void> cancelRegistration(String registrationId) async {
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

      // Block cancellation once the event (including any delay) has started.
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

    try {
      await _client
          .from(Tables.eventRegistrations)
          .update({'status': 'cancelled'})
          .eq('id', registrationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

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

      await _client
          .from(Tables.eventRegistrations)
          .update({'status': 'registered', 'waitlist_position': null})
          .eq('id', nextRegId);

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
      // Keep the cancellation even if promoting the next waitlisted person fails.
      debugPrint('[EventRepository] Waitlist promotion error: $e');
    }
  }

  /// Checks a user in; allowed from checkInWindowMins before start until the event ends (no grace period).
  Future<void> checkIn({
    required String registrationId,
    required DateTime eventStart,
    required DateTime eventEnd,
    int checkInWindowMins = AppConstants.checkInBufferBefore,
  }) async {
    final now = DateTime.now().toUtc();
    final windowStart = eventStart.subtract(
      Duration(minutes: checkInWindowMins),
    );
    final windowEnd = eventEnd;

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

  /// Flags a check-in as disputed while keeping their status as attended.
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

  /// Marks a check-in dispute as reviewed by a leader.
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
}
