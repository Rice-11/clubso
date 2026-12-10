import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/audit_log_model.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import 'admin_session_provider.dart';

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

final dashboardKpisProvider = FutureProvider<DashboardKpis>((ref) async {
  final universityId = await ref.watch(adminUniversityIdProvider.future);
  final response = await SupabaseService.client.rpc(
    'get_dashboard_kpis',
    params: {'p_university_id': universityId},
  );
  return DashboardKpis.fromJson(response as Map<String, dynamic>);
});

class MonthlyEngagement {
  final String label; // e.g. "Oct"
  final int count;

  const MonthlyEngagement({required this.label, required this.count});
}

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

final recentAuditLogsProvider = FutureProvider<List<AuditLogModel>>((
  ref,
) async {
  final service = AuditService.instance;
  return service.fetchLogs(limit: 5);
});
