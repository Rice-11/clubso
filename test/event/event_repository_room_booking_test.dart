library;

import 'package:flutter_test/flutter_test.dart';

import 'package:clubso/core/constants/app_constants.dart';
import 'package:clubso/core/errors/errors.dart';
import 'package:clubso/features/mobile/event/repositories/event_repository.dart';

void main() {
  final repository = EventRepository.instance;

  DateTime date(int day, int hour, [int minute = 0]) =>
      DateTime(2026, 4, day, hour, minute);

  group('EventRepository room booking window', () {
    test('accepts same-day booking that uses full operating window', () {
      expect(
        () => repository.validatePhysicalVenueBookingWindow(
          startTime: date(10, 10),
          endTime: date(10, 18),
        ),
        returnsNormally,
      );
    });

    test('accepts partial slot inside operating window', () {
      expect(
        () => repository.validatePhysicalVenueBookingWindow(
          startTime: date(10, 11),
          endTime: date(10, 13),
        ),
        returnsNormally,
      );
    });

    test('rejects start time before operating window', () {
      expect(
        () => repository.validatePhysicalVenueBookingWindow(
          startTime: date(10, 9, 30),
          endTime: date(10, 12),
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            contains('10:00–18:00'),
          ),
        ),
      );
    });

    test('rejects end time after operating window', () {
      expect(
        () => repository.validatePhysicalVenueBookingWindow(
          startTime: date(10, 15),
          endTime: date(10, 18, 30),
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            contains('10:00–18:00'),
          ),
        ),
      );
    });

    test('rejects non-positive booking duration', () {
      expect(
        () => repository.validatePhysicalVenueBookingWindow(
          startTime: date(10, 13),
          endTime: date(10, 13),
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            contains('after start'),
          ),
        ),
      );
    });

    test('accepts multi-day booking when times stay within daily bounds', () {
      expect(
        () => repository.validatePhysicalVenueBookingWindow(
          startTime: date(10, 13),
          endTime: date(11, 17),
        ),
        returnsNormally,
      );
    });

    test('enforces minimum lead and maximum horizon for schedule window', () {
      final minLeadTime = DateTime.now().add(
        Duration(days: AppConstants.minEventLeadDays - 1),
      );
      expect(
        () => repository.validateEventScheduleWindowForTest(minLeadTime),
        throwsA(isA<ValidationException>()),
      );

      final maxHorizon = DateTime.now().add(
        Duration(days: AppConstants.maxEventAdvanceDays + 1),
      );
      expect(
        () => repository.validateEventScheduleWindowForTest(maxHorizon),
        throwsA(isA<ValidationException>()),
      );
    });

    test('delay conflict validation blocks physical venue conflicts', () {
      expect(
        () => repository.validateDelayedVenueConflictForTest(
          isOnline: false,
          venueId: 'venue-1',
          conflictTitles: const ['Hackathon Finals'],
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            contains('Delay not saved. This venue is already booked'),
          ),
        ),
      );
    });

    test('delay conflict validation allows online events', () {
      expect(
        () => repository.validateDelayedVenueConflictForTest(
          isOnline: true,
          venueId: 'venue-1',
          conflictTitles: const ['Hackathon Finals'],
        ),
        returnsNormally,
      );
    });

    test('delay conflict validation allows no venue conflicts', () {
      expect(
        () => repository.validateDelayedVenueConflictForTest(
          isOnline: false,
          venueId: 'venue-1',
          conflictTitles: const [],
        ),
        returnsNormally,
      );
    });

    test('delay conflict validation blocks legacy venue-name conflicts', () {
      expect(
        () => repository.validateDelayedVenueConflictForTest(
          isOnline: false,
          venueName: 'Badminton Court 1',
          conflictTitles: const ['Delay Conflict Seed 2 - +1 Day Blocker'],
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            contains('Delay not saved. This venue is already booked'),
          ),
        ),
      );
    });

    test('delay conflict fallback name is cleared when venue is changed', () {
      final fallback = repository.resolveDelayConflictFallbackVenueNameForTest(
        originalVenueName: 'Badminton Court 1',
        newVenueId: 'venue-court-2',
      );
      expect(fallback, isNull);
    });

    test(
      'venue candidate generation avoids broad base name when room is separate',
      () {
        final candidates = repository.buildVenueNameCandidatesForTest({
          'name': 'Badminton Court',
          'room': '1',
          'building': 'Sports Complex',
        });
        expect(candidates, contains('Badminton Court 1'));
        expect(candidates, isNot(contains('Badminton Court')));
      },
    );
  });
}
