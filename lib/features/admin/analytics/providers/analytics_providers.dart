/// Analytics data providers for the Admin Dashboard — Optimized (Phase 2).
///
/// Uses two parallel Supabase RPC calls for all aggregation:
///   1. `get_analytics_summary`      — event KPIs, venue, monthly, performance
///   2. `calculate_all_club_health`  — health scores (server-side, replaces
///                                     the previous Dart HealthScoreEngine loops)
///
/// This eliminates the previous pattern of:
///   • Fetching the full `club` table (member_count lookup)
///   • Fetching the full `event` table (6-month window)
///   • 5+ Dart for-loops to aggregate into ClubStats → HealthScoreResult
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/supabase_service.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../dashboard/providers/admin_session_provider.dart';

/// Per-event performance data for attendance ratio analysis.
class EventPerformance {
  /// Event display name.
  final String eventName;

  /// Club that hosted the event.
  final String clubName;

  /// Number of students who registered.
  final int registrations;

  /// Number of students who attended.
  final int attendances;

  /// Attendance / Registration ratio (0.0-1.0).
  double get ratio => registrations > 0 ? attendances / registrations : 0.0;

  const EventPerformance({
    required this.eventName,
    required this.clubName,
    required this.registrations,
    required this.attendances,
  });
}

/// Aggregated analytics data for the dashboard.
class AnalyticsData {
  /// Event type distribution: { 'Workshop': 12, 'Sports': 8, ... }
  final Map<String, int> eventTypeDistribution;

  /// Monthly engagement counts (registrations): { 'Jan': 45, 'Feb': 62, ... }
  final Map<String, int> monthlyAttendance;

  /// Reporting window in months used by the analytics summary RPC.
  final int reportingWindowMonths;

  /// Event statuses included in analytics aggregations.
  final List<String> includedEventStatuses;

  /// Total student hours clocked (events × avg duration in hours).
  final double totalStudentHours;

  /// Average event success rate (attended / registered × 100).
  final double avgSuccessRate;

  /// Top performing club name.
  final String topClubName;

  /// Top performing club's health score.
  final int topClubScore;

  /// List of at-risk clubs (score < 40).
  final List<HealthScoreResult> atRiskClubs;

  /// All club health results (for the PDF report).
  final List<HealthScoreResult> allClubResults;

  /// Total events count.
  final int totalEvents;

  /// Total events count for all-time (same status scope, no date window).
  final int totalEventsAllTime;

  /// Total registrations count.
  final int totalRegistrations;

  /// Total attendances count.
  final int totalAttendances;

  /// Venue utilization: { 'Main Hall': 12, 'Room 203': 5, ... }
  final Map<String, int> venueUtilization;

  /// Per-event attendance vs registration breakdown.
  final List<EventPerformance> eventPerformance;

  const AnalyticsData({
    required this.eventTypeDistribution,
    required this.monthlyAttendance,
    required this.reportingWindowMonths,
    required this.includedEventStatuses,
    required this.totalStudentHours,
    required this.avgSuccessRate,
    required this.topClubName,
    required this.topClubScore,
    required this.atRiskClubs,
    required this.allClubResults,
    required this.totalEvents,
    required this.totalEventsAllTime,
    required this.totalRegistrations,
    required this.totalAttendances,
    required this.venueUtilization,
    required this.eventPerformance,
  });
}

/// Provider that aggregates analytics data using two parallel server-side RPCs,
/// scoped to the admin's university.
///
/// Phase 2 optimisation: health scores are now computed entirely in PostgreSQL
/// via `calculate_all_club_health`, removing:
///   - `clubsFuture`  (full club table download)
///   - `eventsFuture` (full event table download for the last 6 months)
///   - Dart aggregation loops (eventsByClub, statsList, HealthScoreEngine.calculateAll)
///
/// Network footprint: 2 RPC calls (down from 3 queries + heavy Dart processing).
final analyticsDataProvider = FutureProvider<AnalyticsData>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);

  // ── Run both RPCs in parallel ──────────────────────────────────────────────
  final results = await Future.wait([
    // RPC 1: event KPIs, venue utilization, monthly events, event performance
    SupabaseService.client.rpc(
      'get_analytics_summary',
      params: {'p_university_id': universityId},
    ),
    // RPC 2: server-side health scores for all clubs (Phase 2 migration)
    SupabaseService.client.rpc(
      'calculate_all_club_health',
      params: {'p_uni_id': universityId},
    ),
  ]);

  // Verify both RPC responses are present
  if (results.length < 2) {
    throw Exception(
      'Analytics RPC failed: incomplete responses (got ${results.length}, expected 2)',
    );
  }

  final rpcData = results[0] as Map<String, dynamic>;
  final healthRaw = results[1] as List<dynamic>;

  // ── Parse RPC 1: analytics summary ──────────────────────────────────────
  final reportingWindowMonths =
      (rpcData['reporting_window_months'] as num?)?.toInt() ?? 6;
  final includedStatusesRaw = rpcData['included_event_statuses'];
  final includedEventStatuses = includedStatusesRaw is List
      ? includedStatusesRaw.map((e) => e.toString()).toList()
      : const ['approved', 'published', 'completed'];

  final totalEvents = (rpcData['total_events'] as num?)?.toInt() ?? 0;
  final totalEventsAllTime =
      (rpcData['total_events_all_time'] as num?)?.toInt() ?? totalEvents;
  final totalRegistrations =
      (rpcData['total_registrations'] as num?)?.toInt() ?? 0;
  final totalStudentHours =
      (rpcData['total_student_hours'] as num?)?.toDouble() ?? 0.0;

  // Event type distribution
  final typeDistribution = <String, int>{};
  final typeRaw = rpcData['event_type_distribution'];
  if (typeRaw is Map) {
    typeRaw.forEach(
      (k, v) => typeDistribution[k as String] = (v as num).toInt(),
    );
  }

  // Monthly engagement (prefer registrations if the RPC returns it).
  final monthlyEvents = <String, int>{};
  final monthlyRaw = rpcData['monthly_engagement'] ?? rpcData['monthly_events'];
  if (monthlyRaw is List) {
    for (final item in monthlyRaw) {
      final map = item as Map<String, dynamic>;
      monthlyEvents[(map['label'] as String?) ?? '?'] =
          (map['count'] as num?)?.toInt() ?? 0;
    }
  }

  // Venue utilization
  final venueUtil = <String, int>{};
  final venueRaw = rpcData['venue_utilization'];
  if (venueRaw is List) {
    for (final item in venueRaw) {
      final map = item as Map<String, dynamic>;
      venueUtil[(map['name'] as String?) ?? 'Unknown'] =
          (map['count'] as num?)?.toInt() ?? 0;
    }
  }

  // Event performance
  final perfList = <EventPerformance>[];
  final perfRaw = rpcData['event_performance'];
  if (perfRaw is List) {
    for (final item in perfRaw) {
      final map = item as Map<String, dynamic>;
      perfList.add(
        EventPerformance(
          eventName: (map['event_name'] as String?) ?? 'Untitled Event',
          clubName: (map['club_name'] as String?) ?? 'Unknown',
          registrations: (map['registrations'] as num?)?.toInt() ?? 0,
          attendances: (map['attendances'] as num?)?.toInt() ?? 0,
        ),
      );
    }
  }

  final totalAttendances = (rpcData['total_attendances'] as num?)?.toInt() ?? 0;
  final successRateRegistrations =
      (rpcData['success_rate_registrations'] as num?)?.toInt() ??
      totalRegistrations;
  final successRateAttendances =
      (rpcData['success_rate_attendances'] as num?)?.toInt() ??
      totalAttendances;
  final avgSuccess = successRateRegistrations > 0
      ? (successRateAttendances / successRateRegistrations) * 100
      : 0.0;

  // ── Parse RPC 2: server-computed health scores ──────────────────────────
  // `calculate_all_club_health` returns rows already sorted by score DESC.
  // We map each row using the type-safe HealthScoreResult.fromRpc factory.
  final healthResults = healthRaw
      .map((row) => HealthScoreResult.fromRpc(row as Map<String, dynamic>))
      .toList();

  final topClub = healthResults.isNotEmpty ? healthResults.first : null;
  // Include both At Risk and Ghost clubs — both require admin attention (FR 2.3).
  final atRiskClubs = healthResults
      .where(
        (r) =>
            r.status == HealthStatus.atRisk || r.status == HealthStatus.ghost,
      )
      .toList();

  return AnalyticsData(
    eventTypeDistribution: typeDistribution,
    monthlyAttendance: monthlyEvents,
    reportingWindowMonths: reportingWindowMonths,
    includedEventStatuses: includedEventStatuses,
    totalStudentHours: totalStudentHours,
    avgSuccessRate: avgSuccess,
    topClubName: topClub?.clubName ?? 'N/A',
    topClubScore: topClub?.displayScore ?? 0,
    atRiskClubs: atRiskClubs,
    allClubResults: healthResults,
    totalEvents: totalEvents,
    totalEventsAllTime: totalEventsAllTime,
    totalRegistrations: totalRegistrations,
    totalAttendances: totalAttendances,
    venueUtilization: venueUtil,
    eventPerformance: perfList,
  );
});
