library;

import 'package:flutter_test/flutter_test.dart';

import 'package:clubso/core/constants/app_constants.dart';
import 'package:clubso/features/mobile/event/repositories/event_repository.dart';

void main() {
  final repository = EventRepository.instance;

  group('EventRepository occupied venue timetable window', () {
    test('buildRoomWindowUtcRange returns fixed 10:00–18:00 local window', () {
      final date = DateTime(2026, 5, 14, 22, 10);
      final window = repository.buildRoomWindowUtcRange(date);
      final startLocal = window.windowStartUtc.toLocal();
      final endLocal = window.windowEndUtc.toLocal();

      expect(startLocal.year, date.year);
      expect(startLocal.month, date.month);
      expect(startLocal.day, date.day);
      expect(startLocal.hour, AppConstants.roomBookingStartHour);
      expect(startLocal.minute, 0);

      expect(endLocal.year, date.year);
      expect(endLocal.month, date.month);
      expect(endLocal.day, date.day);
      expect(endLocal.hour, AppConstants.roomBookingEndHour);
      expect(endLocal.minute, 0);
    });

    test('evaluatePublishTiming warns before 14 days and blocks before 5 days', () {
      final now = DateTime.now();
      final warnOnly = repository.evaluatePublishTiming(
        now.add(Duration(days: AppConstants.publishWarnBeforeDays - 1)),
      );
      expect(warnOnly.shouldWarn, isTrue);
      expect(warnOnly.shouldBlock, isFalse);

      final blocked = repository.evaluatePublishTiming(
        now.add(Duration(days: AppConstants.publishBlockBeforeDays - 1)),
      );
      expect(blocked.shouldWarn, isTrue);
      expect(blocked.shouldBlock, isTrue);
    });
  });
}
