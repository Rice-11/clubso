/// Unit tests for the Club Health Score Engine.
///
/// Tests FR 2.2 compliance:
///   - Events (40%) + Active Members (40%) + Posts (20%) algorithm
///   - Three status tiers: Healthy (≥70) / At-Risk (30–69) / Ghost (<30)
///   - Trend detection with ±3-point threshold
///   - Batch sorting and HealthScoreResult.fromRpc deserialization
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:clubso/edge/health_score/health_score.dart';
import 'package:clubso/edge/health_score/club_stats.dart';
import 'package:clubso/edge/health_score/health_score_result.dart';

// ─────────────────────────────────────────
// Helper — builds ClubStats with sensible defaults.
// ─────────────────────────────────────────
ClubStats _stats({
  String clubId = 'test-id',
  String clubName = 'Test Club',
  int events = 0,
  int activeMembers = 0,
  int totalMembers = 0,
  int posts = 0,
  double? previousScore,
}) => ClubStats(
  clubId: clubId,
  clubName: clubName,
  totalEventsSemester: events,
  activeMembers: activeMembers,
  totalMembers: totalMembers,
  totalPosts: posts,
  previousScore: previousScore,
);

void main() {
  // ═══════════════════════════════════════════════════════════
  // Group A: Events Pillar (40% weight)
  // ═══════════════════════════════════════════════════════════

  group('Events Pillar (40%)', () {
    test('zero events → eventsScore = 0', () {
      final result = HealthScoreEngine.calculate(_stats(events: 0));
      expect(result.eventsScore, 0.0);
    });

    test('2 events → eventsScore = 50 (half cap of 4)', () {
      final result = HealthScoreEngine.calculate(_stats(events: 2));
      expect(result.eventsScore, closeTo(50.0, 0.01));
    });

    test('4 events → eventsScore = 100 (at cap)', () {
      final result = HealthScoreEngine.calculate(_stats(events: 4));
      expect(result.eventsScore, 100.0);
    });

    test('6 events → eventsScore = 100 (clamped, not 150)', () {
      final result = HealthScoreEngine.calculate(_stats(events: 6));
      expect(result.eventsScore, 100.0);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // Group B: Active Members Pillar (40% weight)
  // ═══════════════════════════════════════════════════════════

  group('Active Members Pillar (40%)', () {
    test('zero total members → membersScore = 0 (no division-by-zero)', () {
      final result = HealthScoreEngine.calculate(
        _stats(activeMembers: 0, totalMembers: 0),
      );
      expect(result.membersScore, 0.0);
    });

    test('4 active out of 10 → membersScore = 40', () {
      final result = HealthScoreEngine.calculate(
        _stats(activeMembers: 4, totalMembers: 10),
      );
      expect(result.membersScore, closeTo(40.0, 0.01));
    });

    test('10 active out of 10 → membersScore = 100', () {
      final result = HealthScoreEngine.calculate(
        _stats(activeMembers: 10, totalMembers: 10),
      );
      expect(result.membersScore, 100.0);
    });

    test('more active than total (data anomaly) → membersScore clamped to 100', () {
      final result = HealthScoreEngine.calculate(
        _stats(activeMembers: 12, totalMembers: 10),
      );
      expect(result.membersScore, 100.0);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // Group C: Posts Pillar (20% weight)
  // ═══════════════════════════════════════════════════════════

  group('Posts Pillar (20%)', () {
    test('zero posts → postsScore = 0', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 0));
      expect(result.postsScore, 0.0);
    });

    test('2 posts → postsScore = 50 (half cap of 4)', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 2));
      expect(result.postsScore, closeTo(50.0, 0.01));
    });

    test('4 posts → postsScore = 100 (at cap)', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 4));
      expect(result.postsScore, 100.0);
    });

    test('8 posts → postsScore = 100 (clamped)', () {
      final result = HealthScoreEngine.calculate(_stats(posts: 8));
      expect(result.postsScore, 100.0);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // Group D: Status Tier Thresholds
  // ═══════════════════════════════════════════════════════════

  group('Status Tier Boundaries', () {
    // We drive score directly via a perfect-pillar setup and verify tier.
    // Perfect events (score=40) + perfect members (score=40) + perfect posts (score=20) = 100
    // To hit specific scores we use partial inputs.

    test('score ≥ 70 → HealthStatus.healthy', () {
      // 4 events (40pts) + 75% members (30pts) + 0 posts (0pts) = 70 → healthy
      final result = HealthScoreEngine.calculate(
        _stats(events: 4, activeMembers: 75, totalMembers: 100, posts: 0),
      );
      expect(result.score, greaterThanOrEqualTo(70.0));
      expect(result.status, HealthStatus.healthy);
    });

    test('score just below 70 → HealthStatus.atRisk', () {
      // 4 events (40pts) + 70% members (28pts) + 0 posts (0pts) = 68 → atRisk
      final result = HealthScoreEngine.calculate(
        _stats(events: 4, activeMembers: 70, totalMembers: 100, posts: 0),
      );
      expect(result.score, lessThan(70.0));
      expect(result.status, HealthStatus.atRisk);
    });

    test('score = 30 → HealthStatus.atRisk (at the floor)', () {
      // 3 events (30pts) + 0 members (0pts) + 0 posts (0pts) = 30 → atRisk
      final result = HealthScoreEngine.calculate(
        _stats(events: 3, activeMembers: 0, totalMembers: 0, posts: 0),
      );
      expect(result.score, closeTo(30.0, 1.0));
      expect(result.status, HealthStatus.atRisk);
    });

    test('score below 30 → HealthStatus.ghost', () {
      // 2 events (20pts) + 0 members + 0 posts = 20 → ghost
      final result = HealthScoreEngine.calculate(
        _stats(events: 2, activeMembers: 0, totalMembers: 0, posts: 0),
      );
      expect(result.score, lessThan(30.0));
      expect(result.status, HealthStatus.ghost);
    });

    test('score = 0 → HealthStatus.ghost', () {
      final result = HealthScoreEngine.calculate(_stats());
      expect(result.score, 0.0);
      expect(result.status, HealthStatus.ghost);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // Group E: Trend Detection
  // ═══════════════════════════════════════════════════════════

  group('Trend Detection', () {
    test('no previous score → HealthTrend.stable', () {
      final result = HealthScoreEngine.calculate(_stats(previousScore: null));
      expect(result.trend, HealthTrend.stable);
    });

    test('score improved by 5 points → HealthTrend.up', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 4, activeMembers: 10, totalMembers: 10, previousScore: 56.0),
      );
      // events=100, members=100, posts=0 → score=80. diff = 80-56 = +24 → up
      expect(result.trend, HealthTrend.up);
    });

    test('score declined by 10 points → HealthTrend.down', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, activeMembers: 0, totalMembers: 10, previousScore: 60.0),
      );
      // score=0, diff = 0-60 = -60 → down
      expect(result.trend, HealthTrend.down);
    });

    test('score changed by less than threshold → HealthTrend.stable', () {
      // Need a score close to the previous. Use previousScore = score + 2.
      // events=2 → 20pts, no members/posts → score=20. prev=22 → diff=-2 → stable
      final result = HealthScoreEngine.calculate(
        _stats(events: 2, previousScore: 22.0),
      );
      expect(result.trend, HealthTrend.stable);
    });

    test('diff exactly at threshold (3.0) → HealthTrend.stable (not triggered)', () {
      // events=2 → 20pts, prev=23 → diff=-3. Threshold must be strictly >3.
      final result = HealthScoreEngine.calculate(
        _stats(events: 2, previousScore: 23.0),
      );
      expect(result.trend, HealthTrend.stable);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // Group F: Weighted Score Sanity
  // ═══════════════════════════════════════════════════════════

  group('Weighted Score Sanity', () {
    test('perfect club scores ≈ 100', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 4, activeMembers: 10, totalMembers: 10, posts: 4),
      );
      expect(result.score, closeTo(100.0, 0.01));
    });

    test('dead club (all zeros) scores exactly 0', () {
      final result = HealthScoreEngine.calculate(_stats());
      expect(result.score, 0.0);
    });

    test('events-only club scores 40 (only events pillar contributes)', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 4, totalMembers: 0, posts: 0),
      );
      // eventsScore=100 × 0.40 = 40. members=0 (no members). posts=0.
      expect(result.score, closeTo(40.0, 0.01));
    });

    test('members-only club scores 40', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, activeMembers: 10, totalMembers: 10, posts: 0),
      );
      // membersScore=100 × 0.40 = 40
      expect(result.score, closeTo(40.0, 0.01));
    });

    test('posts-only club scores 20', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 0, totalMembers: 0, posts: 4),
      );
      // postsScore=100 × 0.20 = 20
      expect(result.score, closeTo(20.0, 0.01));
    });

    test('score is always clamped between 0 and 100', () {
      final result = HealthScoreEngine.calculate(
        _stats(events: 999, activeMembers: 999, totalMembers: 10, posts: 999),
      );
      expect(result.score, lessThanOrEqualTo(100.0));
      expect(result.score, greaterThanOrEqualTo(0.0));
    });
  });

  // ═══════════════════════════════════════════════════════════
  // Group G: Batch Calculation
  // ═══════════════════════════════════════════════════════════

  group('Batch Calculation (calculateAll)', () {
    test('empty list returns empty list without error', () {
      final results = HealthScoreEngine.calculateAll([]);
      expect(results, isEmpty);
    });

    test('results sorted by score descending', () {
      final inputs = [
        _stats(clubId: 'low',  events: 0, totalMembers: 0),   // score ≈ 0
        _stats(clubId: 'high', events: 4, activeMembers: 10, totalMembers: 10, posts: 4), // ≈ 100
        _stats(clubId: 'mid',  events: 2, activeMembers: 5, totalMembers: 10, posts: 2),  // ≈ 50
      ];
      final results = HealthScoreEngine.calculateAll(inputs);
      expect(results.length, 3);
      expect(results[0].clubId, 'high');
      expect(results[1].clubId, 'mid');
      expect(results[2].clubId, 'low');
    });

    test('single club returns single-item list', () {
      final results = HealthScoreEngine.calculateAll([_stats()]);
      expect(results.length, 1);
    });
  });

  // ═══════════════════════════════════════════════════════════
  // Group H: HealthScoreResult.fromRpc Deserialization
  // ═══════════════════════════════════════════════════════════

  group('HealthScoreResult.fromRpc', () {
    test('parses Healthy status correctly', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'abc',
        'club_name': 'Robotics Club',
        'score': 75.0,
        'status': 'Healthy',
        'events_score': 80.0,
        'members_score': 70.0,
        'posts_score': 60.0,
      });
      expect(result.status, HealthStatus.healthy);
      expect(result.score, 75.0);
      expect(result.clubId, 'abc');
    });

    test('parses At-Risk status correctly', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'def',
        'club_name': 'Drama Club',
        'score': 45.0,
        'status': 'At-Risk',
        'events_score': 50.0,
        'members_score': 40.0,
        'posts_score': 30.0,
      });
      expect(result.status, HealthStatus.atRisk);
    });

    test('parses Ghost status correctly', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'ghi',
        'club_name': 'Hiking Club',
        'score': 10.0,
        'status': 'Ghost',
        'events_score': 0.0,
        'members_score': 0.0,
        'posts_score': 0.0,
      });
      expect(result.status, HealthStatus.ghost);
    });

    test('unknown status string falls back to ghost', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'jkl',
        'club_name': 'Mystery Club',
        'score': 50.0,
        'status': 'Zombie',  // not a valid status
      });
      expect(result.status, HealthStatus.ghost);
    });

    test('missing club_id defaults to empty string', () {
      final result = HealthScoreResult.fromRpc({
        'club_name': 'No ID Club',
        'score': 50.0,
        'status': 'Healthy',
      });
      expect(result.clubId, '');
    });

    test('missing score defaults to 0.0', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'mno',
        'club_name': 'No Score Club',
        'status': 'At-Risk',
      });
      expect(result.score, 0.0);
    });

    test('score provided as int (not double) parses without error', () {
      final result = HealthScoreResult.fromRpc({
        'club_id': 'pqr',
        'club_name': 'Int Score Club',
        'score': 75,  // int, not double
        'status': 'Healthy',
      });
      expect(result.score, 75.0);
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
