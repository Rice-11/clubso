library;

import 'package:flutter_test/flutter_test.dart';

import 'package:clubso/features/mobile/notification/repositories/notification_repository.dart';

void main() {
  final repository = NotificationRepository.instance;

  group('NotificationRepository reminderSlotsForDiff', () {
    test('returns 7-day slot when event is within a week and beyond 24h', () {
      final slots = repository.reminderSlotsForDiff(
        const Duration(days: 6, hours: 12),
      );
      expect(slots, contains('7d'));
      expect(slots, isNot(contains('24h')));
      expect(slots, isNot(contains('1h')));
    });

    test('returns 24h slot for 24h window only', () {
      final slots = repository.reminderSlotsForDiff(const Duration(hours: 12));
      expect(slots, contains('24h'));
      expect(slots, isNot(contains('7d')));
      expect(slots, isNot(contains('1h')));
    });

    test('returns 1h slot for last-hour window only', () {
      final slots = repository.reminderSlotsForDiff(
        const Duration(minutes: 45),
      );
      expect(slots, contains('1h'));
      expect(slots, isNot(contains('24h')));
      expect(slots, isNot(contains('7d')));
    });

    test('returns no slots for started or past events', () {
      expect(repository.reminderSlotsForDiff(Duration.zero), isEmpty);
      expect(
        repository.reminderSlotsForDiff(const Duration(minutes: -1)),
        isEmpty,
      );
    });
  });
}
