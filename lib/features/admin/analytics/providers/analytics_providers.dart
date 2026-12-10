/// Loads dashboard analytics data and club health scores in two parallel database calls.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/supabase_service.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../dashboard/providers/admin_session_provider.dart';

class EventPerformance {
  final String eventName;
  final String clubName;
  final int registrations;
  final int attendances;

  double get ratio => registrations > 0 ? attendances / registrations : 0.0;

  const EventPerformance({
    required this.eventName,
    required this.clubName,
    required this.registrations,
    required this.attendances,
  });
}

class AnalyticsData {
  final Map<String, int> eventTypeDistribution;
  final Map<String, int> monthlyAttendance;
  final int reportingWindowMonths;
  final List<String> includedEventStatuses;

  /// Total hours students spent at events (events times average length).
  final double totalStudentHours;

  /// Average percentage of registered students who actually attended.
  final double avgSuccessRate;
  final String topClubName;
  final int topClubScore;

  /// Clubs flagged as At Risk or Ghost.
  final List<HealthScoreResult> atRiskClubs;
  final List<HealthScoreResult> allClubResults;
  final int totalEvents;

  /// All-time event count using the same status filter without a date limit.
  final int totalEventsAllTime;
  final int totalRegistrations;
  final int totalAttendances;
  final Map<String, int> venueUtilization;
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

final analyticsDataProvider = FutureProvider<AnalyticsData>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);

  final results = await Future.wait([
    SupabaseService.client.rpc(
      'get_analytics_summary',
      params: {'p_university_id': universityId},
    ),
    SupabaseService.client.rpc(
      'calculate_all_club_health',
      params: {'p_uni_id': universityId},
    ),
  ]);

  if (results.length < 2) {
    throw Exception(
      'Analytics RPC failed: incomplete responses (got ${results.length}, expected 2)',
    );
  }

  final rpcData = results[0] as Map<String, dynamic>;
  final healthRaw = results[1] as List<dynamic>;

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

  final typeDistribution = <String, int>{};
  final typeRaw = rpcData['event_type_distribution'];
  if (typeRaw is Map) {
    typeRaw.forEach(
      (k, v) => typeDistribution[k as String] = (v as num).toInt(),
    );
  }

  // Prefer registration counts when available, otherwise fall back to event counts.
  final monthlyEvents = <String, int>{};
  final monthlyRaw = rpcData['monthly_engagement'] ?? rpcData['monthly_events'];
  if (monthlyRaw is List) {
    for (final item in monthlyRaw) {
      final map = item as Map<String, dynamic>;
      monthlyEvents[(map['label'] as String?) ?? '?'] =
          (map['count'] as num?)?.toInt() ?? 0;
    }
  }

  final venueUtil = <String, int>{};
  final venueRaw = rpcData['venue_utilization'];
  if (venueRaw is List) {
    for (final item in venueRaw) {
      final map = item as Map<String, dynamic>;
      venueUtil[(map['name'] as String?) ?? 'Unknown'] =
          (map['count'] as num?)?.toInt() ?? 0;
    }
  }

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

  // Health rows come back sorted highest-score first, so the first club is the top club.
  final healthResults = healthRaw
      .map((row) => HealthScoreResult.fromRpc(row as Map<String, dynamic>))
      .toList();

  final topClub = healthResults.isNotEmpty ? healthResults.first : null;
  // Include both At Risk and Ghost clubs since admins need to follow up on both.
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
