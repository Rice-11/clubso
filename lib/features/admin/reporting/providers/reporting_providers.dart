import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class ReportEntry {
  final String id;
  final ReportTemplate template;
  final DateTime generatedAt;
  final String generatedBy;

  ReportEntry({
    required this.id,
    required this.template,
    required this.generatedAt,
    required this.generatedBy,
  });
}

// Reports are created on the spot right now, so this stays empty until we store report history.
final recentReportsProvider = Provider<List<ReportEntry>>((ref) {
  return [];
});
