library;

import 'package:flutter_test/flutter_test.dart';

import 'package:clubso/features/mobile/event/models/event_model.dart';

EventModel _buildEvent({
  required EventStatus status,
  required DateTime start,
  required DateTime end,
  int? delayMinutes,
}) {
  return EventModel(
    id: 'event-1',
    clubId: 'club-1',
    universityId: 'uni-1',
    createdById: 'profile-1',
    title: 'Sample Event',
    description: 'desc',
    status: status,
    eventType: EventType.event,
    startTime: start,
    endTime: end,
    capacity: 50,
    createdAt: DateTime.utc(2026, 1, 1),
    delayMinutes: delayMinutes,
  );
}

void main() {
  group('EventModel runtime phase', () {
    final start = DateTime.utc(2026, 4, 20, 10);
    final end = DateTime.utc(2026, 4, 20, 12);

    test('on-schedule before start', () {
      final event = _buildEvent(
        status: EventStatus.published,
        start: start,
        end: end,
      );

      expect(
        event.runtimePhaseAt(DateTime.utc(2026, 4, 20, 9, 59)),
        EventRuntimePhase.onSchedule,
      );
    });

    test('ongoing from start time (inclusive) until end time (exclusive)', () {
      final event = _buildEvent(
        status: EventStatus.published,
        start: start,
        end: end,
      );

      expect(
        event.runtimePhaseAt(DateTime.utc(2026, 4, 20, 10, 0)),
        EventRuntimePhase.ongoing,
      );
      expect(
        event.runtimePhaseAt(DateTime.utc(2026, 4, 20, 11, 59, 59)),
        EventRuntimePhase.ongoing,
      );
    });

    test('finished from end time onward', () {
      final event = _buildEvent(
        status: EventStatus.published,
        start: start,
        end: end,
      );

      expect(
        event.runtimePhaseAt(DateTime.utc(2026, 4, 20, 12, 0)),
        EventRuntimePhase.finished,
      );
    });
  });

  group('EventModel delayed timing', () {
    final start = DateTime.utc(2026, 5, 1, 10);
    final end = DateTime.utc(2026, 5, 1, 12);

    test('does not double-apply delay when status is delayed', () {
      final delayed = _buildEvent(
        status: EventStatus.delayed,
        start: start,
        end: end,
        delayMinutes: 30,
      );

      expect(delayed.effectiveStartTime, start);
      expect(delayed.effectiveEndTime, end);
    });

    test('applies legacy delay offset for accepted non-delayed statuses', () {
      final publishedWithDelay = _buildEvent(
        status: EventStatus.published,
        start: start,
        end: end,
        delayMinutes: 30,
      );

      expect(
        publishedWithDelay.effectiveStartTime,
        start.add(const Duration(minutes: 30)),
      );
      expect(
        publishedWithDelay.effectiveEndTime,
        end.add(const Duration(minutes: 30)),
      );
    });
  });
}
