/// Event state management for CLUBSO mobile app.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/errors.dart';
import '../../../../edge/tflite_moderator/moderator.dart';
import '../../social/models/moment_bucket_model.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../models/venue_model.dart';
import '../repositories/event_repository.dart';

// ─────────────────────────────────────────
// Shared clock (for time-reactive event UI)
// ─────────────────────────────────────────

final eventNowProvider =
    NotifierProvider.autoDispose<EventNowNotifier, DateTime>(
      EventNowNotifier.new,
    );

class EventNowNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      state = DateTime.now();
    });
    ref.onDispose(() => _timer?.cancel());
    return DateTime.now();
  }
}

// ─────────────────────────────────────────
// Discover events
// ─────────────────────────────────────────

class DiscoverEventsState {
  const DiscoverEventsState({
    this.events = const [],
    this.isLoading = false,
    this.errorMessage,
    this.selectedType,
  });

  final List<EventModel> events;
  final bool isLoading;
  final String? errorMessage;
  final EventType? selectedType;

  List<EventModel> get filtered {
    if (selectedType == null) return events;
    return events.where((e) => e.eventType == selectedType).toList();
  }

  DiscoverEventsState copyWith({
    List<EventModel>? events,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    EventType? selectedType,
    bool clearType = false,
  }) {
    return DiscoverEventsState(
      events: events ?? this.events,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedType: clearType ? null : (selectedType ?? this.selectedType),
    );
  }
}

final discoverEventsProvider =
    NotifierProvider<DiscoverEventsNotifier, DiscoverEventsState>(
      DiscoverEventsNotifier.new,
    );

class DiscoverEventsNotifier extends Notifier<DiscoverEventsState> {
  EventRepository get _repo => EventRepository.instance;

  @override
  DiscoverEventsState build() => const DiscoverEventsState();

  Future<void> load(String universityId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final events = await _repo.getEvents(
        universityId: universityId,
        upcomingOnly: true,
      );
      state = state.copyWith(isLoading: false, events: events);
      // Fire-and-forget: ensure any elapsed events are marked completed in DB.
      _repo.autoCompleteExpiredEvents(universityId).ignore();
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  void filterByType(EventType? type) {
    if (type == null) {
      state = state.copyWith(clearType: true);
    } else {
      state = state.copyWith(selectedType: type);
    }
  }
}

// ─────────────────────────────────────────
// Event detail
// ─────────────────────────────────────────

final eventDetailProvider = FutureProvider.family<EventModel, String>((
  ref,
  eventId,
) async {
  final repo = EventRepository.instance;
  final event = await repo.getEvent(eventId);
  if (event.status == EventStatus.published ||
      event.status == EventStatus.delayed) {
    // Fire-and-forget lifecycle sync for direct deep links into event details.
    repo.autoCompleteExpiredEvents(event.universityId).ignore();
  }
  return event;
});

// ─────────────────────────────────────────
// My events (registered)
// ─────────────────────────────────────────

final myEventsProvider =
    FutureProvider.family<List<EventRegistrationModel>, String>(
      (ref, profileId) =>
          EventRepository.instance.getMyRegistrations(profileId),
    );

// ─────────────────────────────────────────
// Club events (leader view)
// ─────────────────────────────────────────

final clubEventsProvider = FutureProvider.family<List<EventModel>, String>((
  ref,
  clubId,
) async {
  final repo = EventRepository.instance;
  final events = await repo.getClubEvents(clubId);
  // Fire-and-forget lifecycle sync so leader lists self-heal stale statuses.
  repo.autoCompleteExpiredClubEvents(clubId).ignore();
  return events;
});

// ─────────────────────────────────────────
// My registration for a specific event
// ─────────────────────────────────────────

final myRegistrationProvider =
    FutureProvider.family<
      EventRegistrationModel?,
      ({String eventId, String profileId})
    >((ref, args) {
      return EventRepository.instance.getMyRegistration(
        eventId: args.eventId,
        profileId: args.profileId,
      );
    });

// ─────────────────────────────────────────
// Event registration action
// ─────────────────────────────────────────

class EventRegisterState {
  const EventRegisterState({
    this.registration,
    this.isLoading = false,
    this.errorMessage,
  });

  final EventRegistrationModel? registration;
  final bool isLoading;
  final String? errorMessage;

  EventRegisterState copyWith({
    EventRegistrationModel? registration,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return EventRegisterState(
      registration: registration ?? this.registration,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final eventRegisterProvider =
    NotifierProvider<EventRegisterNotifier, EventRegisterState>(
      EventRegisterNotifier.new,
    );

class EventRegisterNotifier extends Notifier<EventRegisterState> {
  EventRepository get _repo => EventRepository.instance;

  @override
  EventRegisterState build() => const EventRegisterState();

  Future<bool> register({
    required String eventId,
    required String profileId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final reg = await _repo.registerForEvent(
        eventId: eventId,
        profileId: profileId,
      );
      state = state.copyWith(isLoading: false, registration: reg);
      _refreshEventProviders(eventId: eventId, profileId: profileId);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> cancel(
    String registrationId, {
    required String eventId,
    required String profileId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.cancelRegistration(registrationId);
      state = state.copyWith(isLoading: false, registration: null);
      _refreshEventProviders(eventId: eventId, profileId: profileId);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  /// Invalidates every provider affected by a registration change.
  void _refreshEventProviders({
    required String eventId,
    required String profileId,
  }) {
    ref.invalidate(eventDetailProvider(eventId));
    ref.invalidate(
      myRegistrationProvider((eventId: eventId, profileId: profileId)),
    );
    ref.invalidate(eventWaitlistProvider(eventId));
    ref.invalidate(myEventsProvider(profileId));
  }
}

// ─────────────────────────────────────────
// Moment bucket
// ─────────────────────────────────────────

final momentBucketProvider = FutureProvider.family<MomentBucketModel?, String>((
  ref,
  eventId,
) async {
  return await EventRepository.instance.getMomentBucket(eventId);
});

// ─────────────────────────────────────────
// Waitlist (public)
// ─────────────────────────────────────────

final eventWaitlistProvider =
    FutureProvider.family<List<EventRegistrationModel>, String>(
      (ref, eventId) => EventRepository.instance.getEventWaitlist(eventId),
    );

// ─────────────────────────────────────────
// Event registrations list (leader)
// ─────────────────────────────────────────

final eventRegistrationsProvider =
    FutureProvider.family<List<EventRegistrationModel>, String>(
      (ref, eventId) => EventRepository.instance.getEventRegistrations(eventId),
    );

// ─────────────────────────────────────────
// Venues for a university
// ─────────────────────────────────────────

final venuesProvider = FutureProvider.family<List<VenueModel>, String>((
  ref,
  universityId,
) {
  return EventRepository.instance.getVenues(universityId);
});

// ─────────────────────────────────────────
// Venue timetable (occupied rooms)
// ─────────────────────────────────────────

final occupiedVenueEventsProvider =
    FutureProvider.family<
      List<EventModel>,
      ({String universityId, DateTime date})
    >((ref, args) {
      return EventRepository.instance.getOccupiedVenueEvents(
        universityId: args.universityId,
        date: args.date,
      );
    });

final venueTimetableDateProvider =
    NotifierProvider<VenueTimetableDateNotifier, DateTime>(
      VenueTimetableDateNotifier.new,
    );

class VenueTimetableDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void setDate(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }
}

// ─────────────────────────────────────────
// Create / Edit event
// ─────────────────────────────────────────

class CreateEventState {
  const CreateEventState({
    this.isLoading = false,
    this.errorMessage,
    this.createdEvent,
    this.publishTiming,
  });

  final bool isLoading;
  final String? errorMessage;
  final EventModel? createdEvent;
  final ({bool shouldWarn, bool shouldBlock, int daysUntilStart})?
  publishTiming;

  CreateEventState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    EventModel? createdEvent,
    ({bool shouldWarn, bool shouldBlock, int daysUntilStart})? publishTiming,
    bool clearPublishTiming = false,
  }) {
    return CreateEventState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      createdEvent: createdEvent ?? this.createdEvent,
      publishTiming: clearPublishTiming
          ? null
          : (publishTiming ?? this.publishTiming),
    );
  }
}

final createEventProvider =
    NotifierProvider<CreateEventNotifier, CreateEventState>(
      CreateEventNotifier.new,
    );

class CreateEventNotifier extends Notifier<CreateEventState> {
  EventRepository get _repo => EventRepository.instance;

  @override
  CreateEventState build() => const CreateEventState();

  Future<EventModel?> create({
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
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final modResult = await Moderator.moderateText('$title\n$description');
      if (!modResult.isApproved) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Your event couldn\'t be submitted. Please review the title or description and try again.',
        );
        return null;
      }

      final event = await _repo.createEvent(
        clubId: clubId,
        createdById: createdById,
        universityId: universityId,
        title: title,
        description: description,
        startTime: startTime,
        endTime: endTime,
        eventType: eventType,
        venueId: venueId,
        venueName: venueName,
        isOnline: isOnline,
        onlineLink: onlineLink,
        capacity: capacity,
        requiresCheckIn: requiresCheckIn,
        registrationDeadline: registrationDeadline,
        categoryName: categoryName,
        agenda: agenda,
      );
      state = state.copyWith(isLoading: false, createdEvent: event);
      ref.invalidate(clubEventsProvider(clubId));
      return event;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<EventModel?> update({
    required String eventId,
    required String clubId,
    required String title,
    required String description,
    required DateTime startTime,
    required DateTime endTime,
    required EventType eventType,
    String? venueId,
    String? venueName,
    required bool isOnline,
    int? capacity,
    required bool requiresCheckIn,
    DateTime? registrationDeadline,
    String? categoryName,
    String? agenda,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final modResult = await Moderator.moderateText('$title\n$description');
      if (!modResult.isApproved) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Your event couldn\'t be submitted. Please review the title or description and try again.',
        );
        return null;
      }

      final event = await _repo.updateEvent(
        eventId: eventId,
        title: title,
        description: description,
        startTime: startTime,
        endTime: endTime,
        eventType: eventType,
        venueId: venueId,
        clearVenueId: venueId == null,
        venueName: venueName,
        clearVenueName: venueName == null || venueName.trim().isEmpty,
        isOnline: isOnline,
        clearOnlineLink: true,
        capacity: capacity,
        requiresCheckIn: requiresCheckIn,
        registrationDeadline: registrationDeadline,
        clearRegistrationDeadline: registrationDeadline == null,
        categoryName: categoryName,
        clearCategoryName: categoryName == null || categoryName.trim().isEmpty,
        agenda: agenda,
        clearAgenda: agenda == null || agenda.trim().isEmpty,
      );

      await _repo.submitForApproval(event.id);
      state = state.copyWith(isLoading: false, createdEvent: event);
      ref.invalidate(eventDetailProvider(eventId));
      ref.invalidate(clubEventsProvider(clubId));
      return event;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<bool> submitForApproval(String eventId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.submitForApproval(eventId);
      state = state.copyWith(isLoading: false);
      ref.invalidate(eventDetailProvider(eventId));
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> publishEvent(String eventId) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearPublishTiming: true,
    );
    try {
      final event = await _repo.getEvent(eventId);
      final timing = _repo.evaluatePublishTiming(event.startTime);
      if (timing.shouldBlock) {
        state = state.copyWith(
          isLoading: false,
          publishTiming: timing,
          errorMessage:
              'Publishing is blocked when an event is less than 5 days away. Change the date and resubmit for approval.',
        );
        return false;
      }
      await _repo.publishEvent(eventId);
      state = state.copyWith(isLoading: false, publishTiming: timing);
      ref.invalidate(eventDetailProvider(eventId));
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }
}

// ─────────────────────────────────────────
// Delay / Cancel event (leader)
// ─────────────────────────────────────────

class EventActionState {
  const EventActionState({
    this.isLoading = false,
    this.errorMessage,
    this.hasVenueConflict = false,
    this.venueConflictTitles = const [],
  });

  final bool isLoading;
  final String? errorMessage;
  final bool hasVenueConflict;
  final List<String> venueConflictTitles;

  EventActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? hasVenueConflict,
    List<String>? venueConflictTitles,
  }) {
    return EventActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      hasVenueConflict: hasVenueConflict ?? this.hasVenueConflict,
      venueConflictTitles: venueConflictTitles ?? this.venueConflictTitles,
    );
  }
}

final eventActionProvider =
    NotifierProvider<EventActionNotifier, EventActionState>(
      EventActionNotifier.new,
    );

class EventActionNotifier extends Notifier<EventActionState> {
  EventRepository get _repo => EventRepository.instance;

  @override
  EventActionState build() => const EventActionState();

  void clearConflict() =>
      state = state.copyWith(hasVenueConflict: false, venueConflictTitles: []);

  Future<bool> delay({
    required String eventId,
    required String clubId,
    required int delayMinutes,
    String? reason,
    String? newVenueId,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      hasVenueConflict: false,
      venueConflictTitles: [],
    );
    try {
      if (reason != null && reason.trim().isNotEmpty) {
        final modResult = await Moderator.moderateText(reason);
        if (!modResult.isApproved) {
          state = state.copyWith(
            isLoading: false,
            errorMessage:
                'Delay reason contains inappropriate content. Please revise it.',
          );
          return false;
        }
      }
      await _repo.delayEvent(
        eventId: eventId,
        delayMinutes: delayMinutes,
        reason: reason ?? '',
        newVenueId: newVenueId,
      );
      state = state.copyWith(isLoading: false);
      ref.invalidate(eventDetailProvider(eventId));
      ref.invalidate(clubEventsProvider(clubId));
      return true;
    } on AppException catch (e) {
      // Venue conflict gets its own inline UI — don't surface as a toast.
      if (e.message.contains('already booked at the delayed time')) {
        final titles = e.message
            .split('\n')
            .where((l) => l.startsWith('• ') && !l.startsWith('• +'))
            .map((l) => l.substring(2).trim())
            .toList();
        state = state.copyWith(
          isLoading: false,
          hasVenueConflict: true,
          venueConflictTitles: titles,
        );
      } else {
        state = state.copyWith(isLoading: false, errorMessage: e.message);
      }
      return false;
    }
  }

  Future<bool> complete(String eventId, {required String clubId}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.completeEvent(eventId);
      state = state.copyWith(isLoading: false);
      ref.invalidate(eventDetailProvider(eventId));
      ref.invalidate(clubEventsProvider(clubId));
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> cancel(
    String eventId, {
    required String clubId,
    required String reason,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final modResult = await Moderator.moderateText(reason);
      if (!modResult.isApproved) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Cancellation reason contains inappropriate content. Please revise it.',
        );
        return false;
      }
      await _repo.cancelEvent(eventId: eventId, reason: reason);
      state = state.copyWith(isLoading: false);
      ref.invalidate(eventDetailProvider(eventId));
      ref.invalidate(clubEventsProvider(clubId));
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }
}
