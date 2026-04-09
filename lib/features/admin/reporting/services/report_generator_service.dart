/// Multi-Template PDF Reporting Engine — FR 5.3.
///
/// Three report templates:
/// 1. Executive Summary — KPIs, engagement trends, narrative
/// 2. Club Health Report — health rankings, ecosystem distribution
/// 3. Event Analytics — attendance ratios, venue utilization, student hours
///
/// All PDFs include university-agnostic branding and an audit footer
/// with timestamp + admin signature block.
library;

import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/models/club_model.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../../admin/analytics/providers/analytics_providers.dart';
import '../../../admin/analytics/providers/club_health_providers.dart';
import '../../club_registry/providers/providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';

// ══════════════════════════════════════════════════════════════════
// Report Generator Service
// ══════════════════════════════════════════════════════════════════

/// Centralized PDF report generator for the Admin Dashboard.
///
/// All templates share branded styling and an audit footer.
abstract final class ReportGeneratorService {
  // ────────────────────────────────────────────────────────────
  // PUBLIC API — One method per template
  // ────────────────────────────────────────────────────────────

  /// Template 1: Executive Summary.
  static Future<void> generateExecutiveSummary(
    BuildContext context,
    WidgetRef ref,
  ) async {
    // Await live data — avoids the stale `.value ?? 0` race where the provider
    // is still loading and the PDF is generated with all-zero KPIs.
    final kpis = await ref.read(dashboardKpisProvider.future);
    final totalClubs = kpis.totalClubs;
    final pendingEvents = kpis.pendingEvents;
    final totalStudents = kpis.totalStudents;
    final chartData = await ref.read(engagementChartProvider.future);

    final monthlyEngagement = <String, int>{};
    for (final m in chartData) {
      monthlyEngagement[m.label] = m.count;
    }

    final adminName = _resolveAdminName();

    await Printing.layoutPdf(
      onLayout: (format) => _buildExecutivePdf(
        format: format,
        totalClubs: totalClubs,
        pendingEvents: pendingEvents,
        totalStudents: totalStudents,
        monthlyEngagement: monthlyEngagement,
        adminName: adminName,
      ),
      name: 'Dashboard_Executive_Summary',
    );
  }

  /// Template 2: Club Health Report.
  static Future<void> generateClubHealthReport(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final healthData = await ref.read(clubHealthProvider.future);
    final allClubs = await ref.read(adminClubListProvider.future);
    final adminName = _resolveAdminName();

    final ghostClubs = allClubs.where((c) => c.status == 'ghost').toList();

    await Printing.layoutPdf(
      onLayout: (format) => _buildClubHealthPdf(
        format: format,
        results: healthData,
        adminName: adminName,
        ghostClubs: ghostClubs,
      ),
      name: 'Club_Health_Report',
    );
  }

  /// Template 3: Event Analytics.
  static Future<void> generateEventAnalytics(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final data = await ref.read(analyticsDataProvider.future);
    final adminName = _resolveAdminName();

    await Printing.layoutPdf(
      onLayout: (format) => _buildEventAnalyticsPdf(
        format: format,
        data: data,
        adminName: adminName,
      ),
      name: 'Event_Analytics_Report',
    );
  }

  // ────────────────────────────────────────────────────────────
  // Shared Helpers
  // ────────────────────────────────────────────────────────────

  static String _resolveAdminName() {
    final user = SupabaseService.currentUser;
    return user?.userMetadata?['full_name'] as String? ??
        user?.email ??
        'Administrator';
  }

  // ════════════════════════════════════════════════════════════
  // SHARED PDF BUILDING BLOCKS
  // ════════════════════════════════════════════════════════════

  // ── Colors ──────────────────────────────────────────────────

  static final _dark = PdfColor.fromHex('#2D3436');
  static final _grey = PdfColor.fromHex('#636E72');
  static final _lightGrey = PdfColor.fromHex('#F0F0F0');
  static final _cardBg = PdfColor.fromHex('#F8F9FA');
  static final _cardBorder = PdfColor.fromHex('#E8EAED');
  static final _brand = PdfColor.fromHex('#3C7853');
  // ignore: unused_field
  static final _warning = PdfColor.fromHex('#E67E22');
  // ignore: unused_field
  static final _success = PdfColor.fromHex('#27AE60');
  // ignore: unused_field
  static final _info = PdfColor.fromHex('#2980B9');

  // ── Text Styles ─────────────────────────────────────────────

  static pw.TextStyle get _h1 =>
      pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _dark);

  static pw.TextStyle get _h2 =>
      pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _grey);

  static pw.TextStyle get _body =>
      pw.TextStyle(fontSize: 11, color: _dark, lineSpacing: 4);

  static pw.TextStyle get _label => pw.TextStyle(fontSize: 10, color: _grey);

  static pw.TextStyle get _value =>
      pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _dark);

  static pw.TextStyle get _small => pw.TextStyle(fontSize: 9, color: _grey);

  // ── Branded Header ──────────────────────────────────────────

  static pw.Widget _header(String reportTitle) {
    final now = DateTime.now();
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: _brand,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'University Management System',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: _dark,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            '$reportTitle - Generated '
            '${now.day}/${now.month}/${now.year} at '
            '${now.hour.toString().padLeft(2, '0')}:'
            '${now.minute.toString().padLeft(2, '0')}',
            style: pw.TextStyle(fontSize: 11, color: _dark),
          ),
        ],
      ),
    );
  }

  // ── Audit Footer ────────────────────────────────────────────

  static pw.Widget _auditFooter(String adminName) {
    final now = DateTime.now();
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 16),
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _cardBorder, width: 1.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          // Timestamp
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Document Generated', style: _small),
              pw.SizedBox(height: 2),
              pw.Text(
                '${now.day}/${now.month}/${now.year} '
                '${now.hour.toString().padLeft(2, '0')}:'
                '${now.minute.toString().padLeft(2, '0')}:'
                '${now.second.toString().padLeft(2, '0')}',
                style: pw.TextStyle(fontSize: 10, color: _dark),
              ),
            ],
          ),

          // Admin Signature Block
          pw.Container(
            width: 180,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _cardBorder),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Prepared By:', style: _small),
                pw.SizedBox(height: 8),
                pw.Container(
                  width: double.infinity,
                  decoration: pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: _grey, width: 0.5),
                    ),
                  ),
                  child: pw.Text(
                    adminName,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: _dark,
                    ),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text('System Administrator', style: _small),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Reusable Widgets ────────────────────────────────────────

  static pw.Widget _kpiBox(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        margin: const pw.EdgeInsets.symmetric(horizontal: 4),
        decoration: pw.BoxDecoration(
          color: _cardBg,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: _cardBorder),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(value, style: _value),
            pw.SizedBox(height: 4),
            pw.Text(label, style: _label),
          ],
        ),
      ),
    );
  }

  static pw.Widget _dataTable({
    required List<String> headers,
    required List<List<String>> data,
  }) {
    return pw.TableHelper.fromTextArray(
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
      cellStyle: pw.TextStyle(fontSize: 10),
      cellAlignment: pw.Alignment.centerLeft,
      headerDecoration: pw.BoxDecoration(color: _lightGrey),
      cellPadding: const pw.EdgeInsets.all(6),
      headers: headers,
      data: data,
    );
  }

  static String _fmtHours(double hours) {
    if (hours >= 1000) return '${(hours / 1000).toStringAsFixed(1)}k hrs';
    return '${hours.round()} hrs';
  }

  // ════════════════════════════════════════════════════════════
  // TEMPLATE 1: EXECUTIVE SUMMARY
  // ════════════════════════════════════════════════════════════

  static Future<Uint8List> _buildExecutivePdf({
    required PdfPageFormat format,
    required int totalClubs,
    required int pendingEvents,
    required int totalStudents,
    required Map<String, int> monthlyEngagement,
    required String adminName,
  }) async {
    // On mobile, offload to background isolate to prevent frame drops.
    // On web, run synchronously (isolates not supported in Flutter Web).
    Future<Uint8List> buildPdf() async {
      final doc = pw.Document(
        title: 'Executive Summary',
        author: 'University Management System',
      );

      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _header('Executive Summary'),
              pw.SizedBox(height: 24),
              pw.Text('Executive Summary', style: _h1),
              pw.SizedBox(height: 12),
              pw.Text(
                'This report provides a snapshot of the current state of the '
                'university club management platform. Key metrics are pulled '
                'in real-time from the dashboard command center.',
                style: _body,
              ),
              pw.SizedBox(height: 24),

              // KPIs
              pw.Text('Dashboard KPIs', style: _h2),
              pw.SizedBox(height: 12),
              pw.Row(
                children: [
                  _kpiBox('Total Clubs', '$totalClubs'),
                  _kpiBox('Pending Events', '$pendingEvents'),
                  _kpiBox('Total Students', '$totalStudents'),
                ],
              ),
              pw.SizedBox(height: 24),

              // Engagement table
              pw.Text('Monthly Engagement', style: _h2),
              pw.SizedBox(height: 4),
              pw.Text(
                'Student registrations over the last 5 months',
                style: _body,
              ),
              pw.SizedBox(height: 12),
              _dataTable(
                headers: ['Month', 'Registrations'],
                data: monthlyEngagement.entries
                    .map((e) => [e.key, '${e.value}'])
                    .toList(),
              ),
              pw.SizedBox(height: 24),

              // Analysis
              pw.Text('Analysis', style: _h2),
              pw.SizedBox(height: 8),
              pw.Text(
                _buildNarrative(
                  totalClubs: totalClubs,
                  pendingEvents: pendingEvents,
                  totalStudents: totalStudents,
                  monthlyEngagement: monthlyEngagement,
                ),
                style: _body,
              ),

              pw.Spacer(),
              _auditFooter(adminName),
            ],
          ),
        ),
      );

      return doc.save();
    }

    return kIsWeb
        ? buildPdf() // Web: run synchronously
        : Isolate.run(buildPdf); // Mobile: background isolate
  }

  static String _buildNarrative({
    required int totalClubs,
    required int pendingEvents,
    required int totalStudents,
    required Map<String, int> monthlyEngagement,
  }) {
    final totalRegs = monthlyEngagement.values.fold<int>(0, (a, b) => a + b);
    final avgPerMonth =
        monthlyEngagement.isEmpty || monthlyEngagement.length == 0
        ? 0
        : totalRegs ~/ monthlyEngagement.length;

    final buf = StringBuffer()
      ..writeln(
        'The platform currently hosts $totalClubs registered clubs '
        'with $totalStudents registered students.',
      )
      ..writeln();

    if (pendingEvents > 0) {
      buf.writeln(
        'There are currently $pendingEvents events pending review. '
        'Prompt review is recommended to maintain engagement momentum.',
      );
    } else {
      buf.writeln('All submitted events have been reviewed.');
    }

    buf
      ..writeln()
      ..writeln(
        'Monthly engagement averages $avgPerMonth registrations '
        'across the reporting period.',
      );

    return buf.toString();
  }

  // ════════════════════════════════════════════════════════════
  // TEMPLATE 2: CLUB HEALTH REPORT
  // ════════════════════════════════════════════════════════════

  static Future<Uint8List> _buildClubHealthPdf({
    required PdfPageFormat format,
    required List<HealthScoreResult> results,
    required String adminName,
    required List<ClubModel> ghostClubs,
  }) async {
    // On mobile, offload to background isolate to prevent frame drops.
    // On web, run synchronously (isolates not supported in Flutter Web).
    Future<Uint8List> buildPdf() async {
      final doc = pw.Document(
        title: 'Club Health Report',
        author: 'University Management System',
      );

      // Categorize clubs using spec-compliant tier enum
      final healthyCount = results
          .where((r) => r.status == HealthStatus.healthy)
          .length;
      final atRiskCount = results
          .where((r) => r.status == HealthStatus.atRisk)
          .length;
      final ghostCount = results
          .where((r) => r.status == HealthStatus.ghost)
          .length;
      final total = results.length;
      final avgScore = total > 0
          ? (results.fold<double>(0, (s, r) => s + r.score) / total).round()
          : 0;

      // Limit to top 10 to fit on one page
      final top10 = results.take(10).toList();

      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _header('Club Health Report'),
              pw.SizedBox(height: 24),
              pw.Text('Campus Ecosystem Health', style: _h1),
              pw.SizedBox(height: 12),
              pw.Text(
                'Composite health scores assess club vitality through '
                'three pillars: Events (40%), Members (40%), and Posts (20%). '
                'Targets: 3 events/semester, 40 members, 10 posts/semester.',
                style: _body,
              ),
              pw.SizedBox(height: 20),

              // KPIs
              pw.Text('Dashboard KPIs', style: _h2),
              pw.SizedBox(height: 12),
              pw.Row(
                children: [
                  _kpiBox('Total Clubs', '$total'),
                  _kpiBox('Avg Score', '$avgScore'),
                  _kpiBox('Ghost Clubs', '$ghostCount'),
                ],
              ),
              pw.SizedBox(height: 20),

              // Distribution summary
              pw.Text('Ecosystem Distribution', style: _h2),
              pw.SizedBox(height: 4),
              pw.Text(
                'Healthy: $healthyCount  |  At Risk: $atRiskCount  |  '
                'Ghost: $ghostCount',
                style: _body,
              ),
              pw.SizedBox(height: 20),

              // Rankings — limited to top 10
              pw.Text('Health Rankings (Top ${top10.length})', style: _h2),
              pw.SizedBox(height: 8),
              _dataTable(
                headers: ['#', 'Club', 'Score', 'Status'],
                data: top10.asMap().entries.map((entry) {
                  final i = entry.key + 1;
                  final r = entry.value;
                  return [
                    '$i',
                    r.clubName,
                    '${r.displayScore}',
                    r.status.label,
                  ];
                }).toList(),
              ),

              if (ghostClubs.isNotEmpty) ...[
                pw.SizedBox(height: 20),
                pw.Text('Clubs Under Observation', style: _h2),
                pw.SizedBox(height: 8),
                _dataTable(
                  headers: ['Club Name', 'Category', 'Faculty'],
                  data: ghostClubs.map((c) {
                    return [c.name, c.category, c.facultyId ?? '-'];
                  }).toList(),
                ),
              ],

              pw.Spacer(),
              _auditFooter(adminName),
            ],
          ),
        ),
      );

      return doc.save();
    }

    return kIsWeb
        ? buildPdf() // Web: run synchronously
        : Isolate.run(buildPdf); // Mobile: background isolate
  }

  // ════════════════════════════════════════════════════════════
  // TEMPLATE 3: EVENT ANALYTICS
  // ════════════════════════════════════════════════════════════

  static Future<Uint8List> _buildEventAnalyticsPdf({
    required PdfPageFormat format,
    required AnalyticsData data,
    required String adminName,
  }) async {
    // On mobile, offload to background isolate to prevent frame drops.
    // On web, run synchronously (isolates not supported in Flutter Web).
    Future<Uint8List> buildPdf() async {
      final doc = pw.Document(
        title: 'Event Analytics Report',
        author: 'University Management System',
      );

      final attendanceRate = data.totalRegistrations > 0
          ? ((data.totalAttendances / data.totalRegistrations) * 100).round()
          : 0;
      final statusScope = data.includedEventStatuses.join(', ');

      doc.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(40),
          footer: (ctx) => _auditFooter(adminName),
          build: (ctx) => [
            _header('Event Analytics'),
            pw.SizedBox(height: 24),
            pw.Text('Event Analytics', style: _h1),
            pw.SizedBox(height: 12),
            pw.Text(
              'Performance metrics for $statusScope events over the last '
              '${data.reportingWindowMonths} months. Draft, pending, '
              'rejected, and cancelled events are excluded.',
              style: _body,
            ),
            pw.SizedBox(height: 20),

            // Performance KPIs
            pw.Text('Key Performance Metrics', style: _h2),
            pw.SizedBox(height: 12),
            pw.Row(
              children: [
                _kpiBox('Total Events', '${data.totalEvents}'),
                _kpiBox('Registrations', '${data.totalRegistrations}'),
                _kpiBox('Attendance Rate', '$attendanceRate%'),
                _kpiBox('Student Hours', _fmtHours(data.totalStudentHours)),
              ],
            ),
            pw.SizedBox(height: 24),

            // Attendance vs Registration
            pw.Text('Attendance vs Registration', style: _h2),
            pw.SizedBox(height: 4),
            pw.Text(
              'Per-event breakdown showing registration turnout.',
              style: _body,
            ),
            pw.SizedBox(height: 8),
            _dataTable(
              headers: ['Event', 'Club', 'Reg.', 'Att.', 'Ratio'],
              data: data.eventPerformance
                  .take(15)
                  .map(
                    (e) => [
                      e.eventName.length > 28
                          ? '${e.eventName.substring(0, 25)}...'
                          : e.eventName,
                      e.clubName.length > 20
                          ? '${e.clubName.substring(0, 17)}...'
                          : e.clubName,
                      '${e.registrations}',
                      '${e.attendances}',
                      '${(e.ratio * 100).round()}%',
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 24),

            // Venue Utilization
            pw.Text('Venue Utilization', style: _h2),
            pw.SizedBox(height: 4),
            pw.Text(
              'Most frequently booked venues - identifies resource '
              'bottlenecks and underutilized spaces.',
              style: _body,
            ),
            pw.SizedBox(height: 10),
            data.venueUtilization.isNotEmpty
                ? _dataTable(
                    headers: ['Venue', 'Bookings', '% of Total'],
                    data: data.venueUtilization.entries.map((e) {
                      final pct = data.totalEvents > 0
                          ? ((e.value / data.totalEvents) * 100).round()
                          : 0;
                      return [e.key, '${e.value}', '$pct%'];
                    }).toList(),
                  )
                : pw.Text(
                    'No venue data available - events may not '
                    'have assigned venues.',
                    style: _body,
                  ),
            pw.SizedBox(height: 24),

            // Event Type Distribution
            pw.Text('Event Type Distribution', style: _h2),
            pw.SizedBox(height: 8),
            _dataTable(
              headers: ['Category', 'Events', '% of Total'],
              data: data.eventTypeDistribution.entries.map((e) {
                final pct = data.totalEvents > 0
                    ? ((e.value / data.totalEvents) * 100).round()
                    : 0;
                return [e.key, '${e.value}', '$pct%'];
              }).toList(),
            ),
            pw.SizedBox(height: 24),

            // Monthly Engagement
            pw.Text('Monthly Engagement', style: _h2),
            pw.SizedBox(height: 4),
            pw.Text(
              'Student registrations aggregated by month '
              '(last ${data.reportingWindowMonths} months).',
              style: _body,
            ),
            pw.SizedBox(height: 8),
            _dataTable(
              headers: ['Month', 'Registrations'],
              data: data.monthlyAttendance.entries
                  .map((e) => [e.key, '${e.value}'])
                  .toList(),
            ),
            pw.SizedBox(height: 24),

            // Engagement Summary
            pw.Text('Engagement Summary', style: _h2),
            pw.SizedBox(height: 8),
            pw.Text(_buildEventNarrative(data), style: _body),
            pw.SizedBox(height: 16),
          ],
        ),
      );

      return doc.save();
    }

    return kIsWeb
        ? buildPdf() // Web: run synchronously
        : Isolate.run(buildPdf); // Mobile: background isolate
  }

  static String _buildEventNarrative(AnalyticsData data) {
    final totalRegs = data.monthlyAttendance.values.fold<int>(
      0,
      (a, b) => a + b,
    );
    final avgPerMonth = data.monthlyAttendance.isNotEmpty
        ? totalRegs ~/ data.monthlyAttendance.length
        : 0;
    final topVenue = data.venueUtilization.isNotEmpty
        ? data.venueUtilization.entries.first.key
        : 'N/A';

    final buf = StringBuffer()
      ..writeln(
        'A total of ${data.totalEvents} approved events generated '
        '${data.totalRegistrations} registrations this semester, '
        'with ${_fmtHours(data.totalStudentHours)} of cumulative '
        'student engagement.',
      )
      ..writeln()
      ..writeln(
        'Monthly registration averages $avgPerMonth students. '
        'The most utilized venue is "$topVenue".',
      );

    return buf.toString();
  }
}
