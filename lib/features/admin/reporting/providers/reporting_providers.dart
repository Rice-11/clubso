/// Reporting Providers — Report Generation & History.
///
/// Tracks generated reports and manages report generation state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Available report templates.
enum ReportTemplate {
  executiveSummary,
  clubHealth,
  eventAnalytics;

  String get displayName => switch (this) {
    ReportTemplate.executiveSummary => 'Executive Summary',
    ReportTemplate.clubHealth => 'Club Health Report',
    ReportTemplate.eventAnalytics => 'Event Analytics',
  };

  String get description => switch (this) {
    ReportTemplate.executiveSummary =>
        'KPIs, engagement trends, and ecosystem narrative',
    ReportTemplate.clubHealth =>
        'Health rankings, distribution analysis, and at-risk clubs',
    ReportTemplate.eventAnalytics =>
        'Attendance ratios, venue utilization, and student hours',
  };

  String get icon => switch (this) {
    ReportTemplate.executiveSummary => '📊',
    ReportTemplate.clubHealth => '❤️',
    ReportTemplate.eventAnalytics => '📅',
  };
}

/// Data class for a generated report entry.
class ReportEntry {
  final String id;
  final ReportTemplate template;
  final DateTime generatedAt;
  final String generatedBy; // Admin name

  ReportEntry({
    required this.id,
    required this.template,
    required this.generatedAt,
    required this.generatedBy,
  });
}

/// Mock recent reports. In production, this could fetch from Supabase
/// audit logs or a dedicated reports table.
final recentReportsProvider = Provider<List<ReportEntry>>((ref) {
  // Return empty list for now — reports are generated on-demand.
  // In production, fetch from a reports table via Supabase.
  return [];
});
