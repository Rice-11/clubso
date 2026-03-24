/// Dashboard KPI Providers — Optimized with Server-Side RPCs.
///
/// Uses Supabase RPC functions for efficient server-side counts
/// instead of streaming entire tables into memory.
/// Monthly engagement chart uses a single RPC with SQL JOIN + GROUP BY.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/models/audit_log_model.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import 'admin_session_provider.dart';

// ════════════════════════════════════════════════════════════════
// Dashboard KPIs — Single RPC Call
// ════════════════════════════════════════════════════════════════

/// Data class for dashboard KPIs.
class DashboardKpis {
  final int totalClubs;
  final int pendingEvents;
  final int totalStudents;

  const DashboardKpis({
    required this.totalClubs,
    required this.pendingEvents,
    required this.totalStudents,
  });

  factory DashboardKpis.fromJson(Map<String, dynamic> json) {
    return DashboardKpis(
      totalClubs: (json['total_clubs'] as num?)?.toInt() ?? 0,
      pendingEvents: (json['pending_events'] as num?)?.toInt() ?? 0,
      totalStudents: (json['total_students'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Fetches all 3 dashboard KPIs in a single RPC call, scoped to the
/// admin's university.
///
/// Replaces the old pattern of streaming 3 entire tables
/// (club, event, student) and counting rows in Dart.
/// Now the server returns just 3 integers in one round-trip.
final dashboardKpisProvider = FutureProvider<DashboardKpis>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final response = await SupabaseService.client.rpc(
    'get_dashboard_kpis',
    params: {'p_university_id': universityId},
  );
  return DashboardKpis.fromJson(response as Map<String, dynamic>);
});


// ════════════════════════════════════════════════════════════════
// Monthly Engagement Chart — Single RPC Call
// ════════════════════════════════════════════════════════════════

/// Data class for a single month's engagement.
class MonthlyEngagement {
  final String label; // e.g. "Oct"
  final int count;

  const MonthlyEngagement({required this.label, required this.count});
}

/// Fetches registration counts aggregated by month using a
/// server-side SQL JOIN + GROUP BY, scoped to the admin's university.
///
/// Replaces the old pattern of:
///   1. Fetch all events in date range
///   2. Fetch all registrations for those event IDs
///   3. Manual join and tally in Dart
/// Now: one RPC call returns pre-aggregated monthly data.
final engagementChartProvider = FutureProvider<List<MonthlyEngagement>>((
  ref,
) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final response = await SupabaseService.client.rpc(
    'get_monthly_engagement',
    params: {'months_back': 5, 'p_university_id': universityId},
  );

  final list = response as List? ?? [];
  return list.map((item) {
    final map = item as Map<String, dynamic>;
    return MonthlyEngagement(
      label: (map['label'] as String?) ?? '?',
      count: (map['count'] as num?)?.toInt() ?? 0,
    );
  }).toList();
});

// ════════════════════════════════════════════════════════════════
// Recent Audit Activity — Last 5 Entries
// ════════════════════════════════════════════════════════════════

/// Fetches the 5 most recent audit log entries for the dashboard
/// activity feed.
///
/// Lightweight version of `auditLogsProvider` — only returns 5 items.
final recentAuditLogsProvider = FutureProvider<List<AuditLogModel>>((
  ref,
) async {
  final service = AuditService.instance;
  return service.fetchLogs(limit: 5);
});
