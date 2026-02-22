/// Analytics data providers for the Admin Dashboard.
///
/// Aggregates data from Supabase for charts and KPIs.
/// All chart widgets consume these providers for reactive updates.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../edge/health_score/club_stats.dart';
import '../../../../edge/health_score/health_score.dart';
import '../../../../edge/health_score/health_score_result.dart';

/// Aggregated analytics data for the dashboard.
class AnalyticsData {
  /// Event type distribution: { 'Workshop': 12, 'Sports': 8, ... }
  final Map<String, int> eventTypeDistribution;

  /// Monthly attendance: { 'Jan': 45, 'Feb': 62, ... }
  final Map<String, int> monthlyAttendance;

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

  /// Total registrations count.
  final int totalRegistrations;

  /// Total attendances count.
  final int totalAttendances;

  const AnalyticsData({
    required this.eventTypeDistribution,
    required this.monthlyAttendance,
    required this.totalStudentHours,
    required this.avgSuccessRate,
    required this.topClubName,
    required this.topClubScore,
    required this.atRiskClubs,
    required this.allClubResults,
    required this.totalEvents,
    required this.totalRegistrations,
    required this.totalAttendances,
  });
}

/// Provider that aggregates analytics data from Supabase.
///
/// Fetches events, registrations, categories, and clubs,
/// then computes chart data and KPIs.
final analyticsDataProvider = FutureProvider<AnalyticsData>((ref) async {
  final now = DateTime.now();
  final semesterStart = DateTime(now.year, now.month - 6, now.day);

  // ── Fetch data in parallel ─────────────────────────
  final eventsFuture = SupabaseService.from(Tables.event)
      .select('id, club_id, start_time, end_time, status')
      .eq('status', 'approved')
      .gte('start_time', semesterStart.toIso8601String());

  final clubsFuture = SupabaseService.from(Tables.club).select('id, name');

  final results = await Future.wait([eventsFuture, clubsFuture]);
  final allEvents = results[0] as List;
  final allClubs = results[1] as List;

  // Fetch registrations for these events
  final eventIds = allEvents.map((e) => e['id'] as String).toList();

  List<dynamic> allRegistrations = [];
  if (eventIds.isNotEmpty) {
    // TODO: Add 'attended' column when attendance tracking is implemented
    allRegistrations = await SupabaseService.from(
      Tables.eventRegistrations,
    ).select('event_id').inFilter('event_id', eventIds);
  }

  // ── Event Type Distribution ────────────────────────
  // TODO: Join with event_categories table when category_id FK is added to event
  final typeDistribution = <String, int>{};
  if (allEvents.isNotEmpty) {
    typeDistribution['General'] = allEvents.length;
  }

  // ── Monthly Attendance ─────────────────────────────
  const monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final monthlyAttendance = <String, int>{};

  // Initialize last 6 months
  for (var i = 5; i >= 0; i--) {
    final month = DateTime(now.year, now.month - i, 1);
    monthlyAttendance[monthNames[month.month - 1]] = 0;
  }

  // Count registrations per month (no 'attended' column yet)
  for (final reg in allRegistrations) {
    final eventId = reg['event_id'] as String;
    final event = allEvents.where((e) => e['id'] == eventId).firstOrNull;
    if (event == null) continue;
    final startTime = DateTime.parse(event['start_time'] as String);
    final monthKey = monthNames[startTime.month - 1];
    if (monthlyAttendance.containsKey(monthKey)) {
      monthlyAttendance[monthKey] = (monthlyAttendance[monthKey] ?? 0) + 1;
    }
  }

  // ── KPIs ───────────────────────────────────────────
  // Total student hours (sum of event durations × attendees)
  var totalHours = 0.0;
  for (final event in allEvents) {
    final start = DateTime.parse(event['start_time'] as String);
    final end = DateTime.parse(event['end_time'] as String);
    final durationHours = end.difference(start).inMinutes / 60.0;
    // No 'attended' column — count all registrations as attendees
    final attendeesCount = allRegistrations
        .where((r) => r['event_id'] == event['id'])
        .length;
    totalHours += durationHours * attendeesCount;
  }

  final totalRegistrations = allRegistrations.length;
  // No 'attended' column — assume all registrations = attendance
  final totalAttendances = totalRegistrations;
  final avgSuccess = totalRegistrations > 0
      ? (totalAttendances / totalRegistrations) * 100
      : 0.0;

  // ── Club Health Scores ─────────────────────────────
  final thirtyDaysAgo = now.subtract(const Duration(days: 30));
  final statsList = <ClubStats>[];

  for (final club in allClubs) {
    final clubId = club['id'] as String;
    final clubName = (club['name'] as String?) ?? 'Unknown Club';
    final clubEvents = allEvents.where((e) => e['club_id'] == clubId).toList();

    final recentEvents = clubEvents.where((e) {
      final startTime = DateTime.parse(e['start_time'] as String);
      return startTime.isAfter(thirtyDaysAgo);
    }).length;

    final activeMonthSet = <String>{};
    for (final e in clubEvents) {
      final startTime = DateTime.parse(e['start_time'] as String);
      activeMonthSet.add('${startTime.year}-${startTime.month}');
    }

    final clubEventIds = clubEvents.map((e) => e['id'] as String).toSet();
    final clubRegs = allRegistrations.where(
      (r) => clubEventIds.contains(r['event_id'] as String),
    );

    statsList.add(
      ClubStats(
        clubId: clubId,
        clubName: clubName,
        totalEventsLast30Days: recentEvents,
        totalRegistrations: clubRegs.length,
        totalAttendances: clubRegs.length, // No 'attended' column yet
        activeMonths: activeMonthSet.length,
      ),
    );
  }

  final healthResults = HealthScoreEngine.calculateAll(statsList);
  final topClub = healthResults.isNotEmpty ? healthResults.first : null;
  final atRiskClubs = healthResults
      .where((r) => r.status == HealthStatus.atRisk)
      .toList();

  return AnalyticsData(
    eventTypeDistribution: typeDistribution,
    monthlyAttendance: monthlyAttendance,
    totalStudentHours: totalHours,
    avgSuccessRate: avgSuccess,
    topClubName: topClub?.clubName ?? 'N/A',
    topClubScore: topClub?.displayScore ?? 0,
    atRiskClubs: atRiskClubs,
    allClubResults: healthResults,
    totalEvents: allEvents.length,
    totalRegistrations: totalRegistrations,
    totalAttendances: totalAttendances,
  );
});
