part of 'event_repository.dart';

extension EventVenueRepositoryPart on EventRepository {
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

  /// Finds other events using this venue at the same time (back-to-back bookings are allowed).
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

      // Also match by venue name to catch older rows with missing or mismatched venue IDs.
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

  /// Returns the 10:00-18:00 local room booking window in UTC for this date.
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

  /// Lists events using physical rooms between 10:00 and 18:00 on this date.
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

      // Fill in missing venue names for older rows that only saved venue_id.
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

    // Skip the plain venue name when a room number exists (e.g. "Court" + "1")
    // so we don't match other rooms.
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

  String? resolveDelayConflictFallbackVenueNameForTest({
    String? originalVenueName,
    String? newVenueId,
  }) {
    return _resolveDelayConflictFallbackVenueName(
      originalVenueName: originalVenueName,
      newVenueId: newVenueId,
    );
  }

  Set<String> buildVenueNameCandidatesForTest(Map<String, dynamic>? venueRow) {
    return _buildVenueNameCandidates(venueRow);
  }

  /// Physical rooms can only be booked between 10:00 and 18:00 local time.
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
}
