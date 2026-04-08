library;

import 'package:clubso/edge/discovery_recommendation/discovery_recommendation_engine.dart';
import 'package:clubso/features/mobile/club/models/club_model.dart';
import 'package:clubso/features/mobile/event/models/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

ClubModel _club({
  required String id,
  required String name,
  required String description,
  required String category,
  int members = 30,
}) {
  return ClubModel(
    id: id,
    universityId: 'uni-1',
    ownerId: 'owner-1',
    name: name,
    description: description,
    category: category,
    status: ClubStatus.active,
    memberCount: members,
    createdAt: DateTime.utc(2026, 1, 1),
  );
}

EventModel _event({
  required String id,
  required String title,
  required String description,
  required DateTime startTime,
  String? categoryName,
  EventType eventType = EventType.event,
  int registeredCount = 20,
  int capacity = 100,
}) {
  return EventModel(
    id: id,
    clubId: 'club-$id',
    universityId: 'uni-1',
    createdById: 'creator-1',
    title: title,
    description: description,
    status: EventStatus.published,
    eventType: eventType,
    startTime: startTime,
    endTime: startTime.add(const Duration(hours: 2)),
    capacity: capacity,
    registeredCount: registeredCount,
    createdAt: DateTime.utc(2026, 1, 1),
    categoryName: categoryName,
    clubName: 'Club $id',
  );
}

void main() {
  final now = DateTime.utc(2026, 4, 1, 10);

  group('DiscoveryRecommendationEngine.rankClubs', () {
    test('prioritizes clubs matching selected interests', () {
      final ranked = DiscoveryRecommendationEngine.rankClubs(
        clubs: [
          _club(
            id: 'club-tech',
            name: 'Tech Builders Society',
            description: 'Coding workshops, AI talks, and hackathons.',
            category: 'Academic',
            members: 80,
          ),
          _club(
            id: 'club-sports',
            name: 'Campus Football Club',
            description: 'Weekly football drills and tournaments.',
            category: 'Sports',
            members: 120,
          ),
          _club(
            id: 'club-music',
            name: 'Acoustic Music Circle',
            description: 'Jam nights and live performances.',
            category: 'Arts',
            members: 60,
          ),
        ],
        interests: const ['Technology', 'Gaming', 'Reading'],
      );

      expect(ranked.first.id, 'club-tech');
    });

    test('excludes clubs already joined by user', () {
      final ranked = DiscoveryRecommendationEngine.rankClubs(
        clubs: [
          _club(
            id: 'club-tech',
            name: 'Tech Builders Society',
            description: 'Coding workshops, AI talks, and hackathons.',
            category: 'Academic',
          ),
          _club(
            id: 'club-sports',
            name: 'Campus Football Club',
            description: 'Weekly football drills and tournaments.',
            category: 'Sports',
          ),
        ],
        interests: const ['Technology', 'Gaming', 'Reading'],
        excludedClubIds: const {'club-tech'},
      );

      expect(ranked.any((club) => club.id == 'club-tech'), isFalse);
    });
  });

  group('DiscoveryRecommendationEngine.rankEvents', () {
    test('prioritizes strong interest matches', () {
      final ranked = DiscoveryRecommendationEngine.rankEvents(
        events: [
          _event(
            id: 'event-tech',
            title: 'AI Hackathon Kickoff',
            description: 'Build with data and AI in a coding sprint.',
            categoryName: 'Technology',
            startTime: now.add(const Duration(days: 3)),
          ),
          _event(
            id: 'event-sports',
            title: 'Football Friendly',
            description: 'Weekly sports meetup and scrimmage match.',
            categoryName: 'Recreation & Sports',
            startTime: now.add(const Duration(days: 1)),
          ),
        ],
        interests: const ['Technology', 'Entrepreneurship', 'Reading'],
        now: now,
      );

      expect(ranked.first.id, 'event-tech');
    });

    test('falls back to freshness when interests are empty', () {
      final ranked = DiscoveryRecommendationEngine.rankEvents(
        events: [
          _event(
            id: 'event-later',
            title: 'Leadership Dialogue',
            description: 'Panel with student leaders.',
            startTime: now.add(const Duration(days: 5)),
          ),
          _event(
            id: 'event-soon',
            title: 'Campus Mixer',
            description: 'Social event open to all students.',
            startTime: now.add(const Duration(hours: 20)),
          ),
        ],
        interests: const [],
        now: now,
      );

      expect(ranked.first.id, 'event-soon');
    });

    test('excludes events from provided exclusion set', () {
      final ranked = DiscoveryRecommendationEngine.rankEvents(
        events: [
          _event(
            id: 'event-1',
            title: 'Tech Night',
            description: 'Hands-on coding challenge.',
            categoryName: 'Technology',
            startTime: now.add(const Duration(days: 2)),
          ),
          _event(
            id: 'event-2',
            title: 'Open Talk',
            description: 'Community forum with speakers.',
            startTime: now.add(const Duration(days: 2)),
          ),
        ],
        interests: const ['Technology', 'Gaming', 'Reading'],
        now: now,
        excludedEventIds: const {'event-1'},
      );

      expect(ranked.any((event) => event.id == 'event-1'), isFalse);
    });

    test('uses hosting club category as an additional interest signal', () {
      final ranked = DiscoveryRecommendationEngine.rankEvents(
        events: [
          _event(
            id: 'event-a',
            title: 'Session A',
            description: 'General sharing session.',
            startTime: now.add(const Duration(days: 2)),
          ),
          _event(
            id: 'event-b',
            title: 'Session B',
            description: 'General sharing session.',
            startTime: now.add(const Duration(days: 2)),
          ),
        ],
        interests: const ['Technology', 'Gaming', 'Reading'],
        now: now,
        clubCategoryById: const {
          'club-event-a': 'Academic',
          'club-event-b': 'Sports',
        },
      );

      expect(ranked.first.id, 'event-a');
    });

    test(
      'applies deterministic personalization tie-break for equal events',
      () {
        final events = [
          _event(
            id: 'event-a',
            title: 'Event A',
            description: 'General event',
            startTime: now.add(const Duration(days: 2)),
            registeredCount: 10,
            capacity: 100,
          ),
          _event(
            id: 'event-b',
            title: 'Event B',
            description: 'General event',
            startTime: now.add(const Duration(days: 2)),
            registeredCount: 10,
            capacity: 100,
          ),
          _event(
            id: 'event-c',
            title: 'Event C',
            description: 'General event',
            startTime: now.add(const Duration(days: 2)),
            registeredCount: 10,
            capacity: 100,
          ),
        ];

        const seed = 'profile-42|technology|reading|gaming';
        final ranked = DiscoveryRecommendationEngine.rankEvents(
          events: events,
          interests: const [],
          now: now,
          personalizationSeed: seed,
        );

        final expected = [...events]
          ..sort((a, b) {
            final aBucket = _personalizationBucket(seed: seed, itemId: a.id);
            final bBucket = _personalizationBucket(seed: seed, itemId: b.id);
            final bucketCmp = bBucket.compareTo(aBucket);
            if (bucketCmp != 0) return bucketCmp;
            return a.title.compareTo(b.title);
          });

        expect(
          ranked.map((e) => e.id).toList(),
          expected.map((e) => e.id).toList(),
        );
      },
    );
  });
}

int _personalizationBucket({required String seed, required String itemId}) {
  final hash = _stableHash('$seed|$itemId');
  return hash % 97;
}

int _stableHash(String input) {
  var hash = 2166136261;
  for (final code in input.codeUnits) {
    hash ^= code;
    hash = (hash * 16777619) & 0x7fffffff;
  }
  return hash;
}
