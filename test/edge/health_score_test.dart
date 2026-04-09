/// Unit tests for the Club Health Score Engine.
///
/// Current targets:
///   - Events (40%): 3 per semester
///   - Members (40%): 40 active members overall
///   - Posts (20%): 10 per semester
///   - Tiers: Healthy (>=60), At Risk (30-59), Ghost (<30)
library;

import 'package:clubso/edge/health_score/club_stats.dart';
import 'package:clubso/edge/health_score/health_score.dart';
import 'package:clubso/edge/health_score/health_score_result.dart';
import 'package:flutter_test/flutter_test.dart';

ClubStats _stats({
  String clubId = 'test-id',
  String clubName = 'Test Club',
  int events = 0,
  int totalMembers = 0,
  int posts = 0,
  double? previousScore,
}) => ClubStats(
  clubId: clubId,
  clubName: clubName,
  totalEventsSemester: events,
  totalMembers: totalMembers,
  totalPosts: posts,
  previousScore: previousScore,
);

void main() {
  group('Events Pillar (target = 3)', () {
    test('0 events -> 0', () {
      final result = HealthScoreEngine.calculate(_stats(events: 0));
      expect(result.eventsScore, 0.0);
    });

    test('1 event -> 33.33', () {
      final result = HealthScoreEngine.calculate(_stats(events: 1));
      expect(result.eventsScore, closeTo(33.33, 0.01));
    });

    test('3 events -> 100', () {
      final result = HealthScoreEngine.calculate(_stats(events: 3));
      expect(result.eventsScore, 100.0);
    });

    test('5 events -> clamped to 100', () {
      final result = HealthScoreEngine.calculate(_stats(events: 5));
      expect(result.eventsScore, 100.0);
    });
  });

  group('Members Pillar (target = 40)', () {
    test('0 members -> 0', () {
      final result = HealthScoreEngine.calculate(_stats(totalMembers: 0));
      expect(result.membersScore, 0.0);
    });

    test('20 members -> 50', () {
      final result = HealthScoreEngine.calculate(_stats(totalMembers: 20));
      expect(result.membersScore, closeTo(50.0, 0.01));
    });

    test('40 members -> 100', () {
      final result = HealthScoreEngine.calculate(_stats(totalMembers: 40));
      expect(result.membersScore, 100.0);
    });

    test('80 members -> clamped to 100', () {
      final result = HealthScoreEngine.calculate(_stats(totalMembers: 80));
      expect(result.membersScore, 100.0);
    });
  });

  group('Posts Pillar (target = 10)', () {
    test('0 posts -> 0', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 0));
      expect(result.postsScore, 0.0);
    });

    test('5 posts -> 50', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 5));
      expect(result.postsScore, closeTo(50.0, 0.01));
    });

    test('10 posts -> 100', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 10));
      expect(result.postsScore, 100.0);
    });

    test('20 posts -> clamped to 100', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 20));
      expect(result.postsScore, 100.0);
    });
  });

  group('Status tiers', () {
    test('score >= 60 -> healthy', () {
      // events=3 => 40 pts, members=20 => 20 pts, posts=0 => 0 pts
      final result = HealthScoreEngine.calculate(
        _stats(events: 3, totalMembers: 20, posts: 0),
      );
      expect(result.score, closeTo(60.0, 0.01));
      expect(result.status, HealthStatus.healthy);
    });

    test('score between 30 and 59 -> atRisk', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 2, totalMembers: 10, posts: 0),
      );
      expect(result.score, inInclusiveRange(30.0, 59.99));
      expect(result.status, HealthStatus.atRisk);
    });

    test('score exactly 30 -> atRisk', () {
      // members=30 => membersScore 75 => weighted 30
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, totalMembers: 30, posts: 0),
      );
      expect(result.score, closeTo(30.0, 0.01));
      expect(result.status, HealthStatus.atRisk);
    });

    test('score below 30 -> ghost', () {
      // members=20 => membersScore 50 => weighted 20
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, totalMembers: 20, posts: 0),
      );
      expect(result.score, lessThan(30.0));
      expect(result.status, HealthStatus.ghost);
    });
  });

  group('Trend detection', () {
    test('no previous score -> stable', () {
      final result = HealthScoreEngine.calculate(_stats(previousScore: null));
      expect(result.trend, HealthTrend.stable);
    });

    test('improves by >3 -> up', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 3, totalMembers: 40, posts: 10, previousScore: 90.0),
      );
      expect(result.score, closeTo(100.0, 0.01));
      expect(result.trend, HealthTrend.up);
    });

    test('declines by >3 -> down', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, totalMembers: 0, posts: 0, previousScore: 10.0),
      );
      expect(result.trend, HealthTrend.down);
    });

    test('changes by <3 -> stable', () {
      // events=3, members=0, posts=0 => score 40
      final result = HealthScoreEngine.calculate(
        _stats(events: 3, totalMembers: 0, posts: 0, previousScore: 42.0),
      );
      expect(result.trend, HealthTrend.stable);
    });

    test('changes by exactly 3 -> stable', () {
      // score 40, previous 43 => diff -3 (threshold is strict)
      final result = HealthScoreEngine.calculate(
        _stats(events: 3, totalMembers: 0, posts: 0, previousScore: 43.0),
      );
      expect(result.trend, HealthTrend.stable);
    });
  });

  group('Weighted score sanity', () {
    test('perfect club -> 100', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 3, totalMembers: 40, posts: 10),
      );
      expect(result.score, closeTo(100.0, 0.01));
    });

    test('all zero -> 0', () {
      final result = HealthScoreEngine.calculate(_stats());
      expect(result.score, 0.0);
    });

    test('events-only -> 40', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 3, totalMembers: 0, posts: 0),
      );
      expect(result.score, closeTo(40.0, 0.01));
    });

    test('members-only -> 40', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, totalMembers: 40, posts: 0),
      );
      expect(result.score, closeTo(40.0, 0.01));
    });

    test('posts-only -> 20', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, totalMembers: 0, posts: 10),
      );
      expect(result.score, closeTo(20.0, 0.01));
    });
  });

  group('Batch calculation', () {
    test('empty input returns empty output', () {
      final results = HealthScoreEngine.calculateAll([]);
      expect(results, isEmpty);
    });

    test('sorted by score descending', () {
      final results = HealthScoreEngine.calculateAll([
        _stats(clubId: 'low', events: 0, totalMembers: 0, posts: 0),
        _stats(clubId: 'high', events: 3, totalMembers: 40, posts: 10),
        _stats(clubId: 'mid', events: 2, totalMembers: 20, posts: 5),
      ]);

      expect(results.map((e) => e.clubId), ['high', 'mid', 'low']);
    });
  });

  group('HealthScoreResult.fromRpc', () {
    test('parses status labels with spaces and hyphens', () {
      final spaced = HealthScoreResult.fromRpc({
        'club_id': 'c1',
        'club_name': 'Club One',
        'score': 45.0,
        'status': 'At Risk',
      });
      final hyphen = HealthScoreResult.fromRpc({
        'club_id': 'c2',
        'club_name': 'Club Two',
        'score': 45.0,
        'status': 'At-Risk',
      });

      expect(spaced.status, HealthStatus.atRisk);
      expect(hyphen.status, HealthStatus.atRisk);
    });

    test('parses previous/current/delta fields', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'abc',
        'club_name': 'Robotics Club',
        'score': 62.0,
        'previous_score': 62.0,
        'current_score': 70.0,
        'score_delta': 8.0,
        'trend': 'up',
        'status': 'Healthy',
        'events_score': 100.0,
        'members_score': 75.0,
        'posts_score': 60.0,
      });

      expect(result.previousDisplayScore, 62);
      expect(result.currentDisplayScore, 70);
      expect(result.scoreDelta, closeTo(8.0, 0.01));
      expect(result.trend, HealthTrend.up);
    });

    test('prefers all-time events count for display when provided', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'evt',
        'club_name': 'Event Heavy Club',
        'score': 75.0,
        'status': 'Healthy',
        'events_score': 100.0,
        'events_count_current': 3,
        'events_count_total': 60,
      });

      expect(result.currentEventsCount, 3);
      expect(result.displayEventsCount, 60);
    });

    test('fallbacks when comparative fields are missing', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'xyz',
        'club_name': 'Fallback Club',
        'score': 48.4,
        'status': 'At Risk',
      });

      expect(result.previousDisplayScore, 48);
      expect(result.currentDisplayScore, 48);
      expect(result.scoreDeltaDisplay, 0);
      expect(result.trend, HealthTrend.stable);
    });

    test('displayScore rounds correctly', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'stu',
        'club_name': 'Round Club',
        'score': 74.6,
        'status': 'Healthy',
      });
      expect(result.displayScore, 75);
    });
  });
}
