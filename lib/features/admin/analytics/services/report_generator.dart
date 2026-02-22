/// Report Generator — Executive PDF Export.
///
/// Generates a multi-page PDF with university-agnostic branding,
/// executive summary, KPI data tables, and club health rankings.
/// Uses the `pdf` package for document creation and `printing`
/// for preview/save.
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../providers/analytics_providers.dart';

/// Service to translate analytics data into a professional PDF.
abstract final class ReportGenerator {
  /// Generate and show the PDF preview.
  static Future<void> generateAndPreview(
    BuildContext context,
    AnalyticsData data,
  ) async {
    await Printing.layoutPdf(
      onLayout: (format) => _buildPdf(data, format),
      name: 'CLUBSO_Executive_Report',
    );
  }

  static Future<Uint8List> _buildPdf(
    AnalyticsData data,
    PdfPageFormat format,
  ) async {
    final doc = pw.Document(
      title: 'Executive Report',
      author: 'University Management System',
    );

    // ── Header style constants ────────────────────────
    final headerStyle = pw.TextStyle(
      fontSize: 22,
      fontWeight: pw.FontWeight.bold,
      color: PdfColor.fromHex('#2D3436'),
    );
    final subHeaderStyle = pw.TextStyle(
      fontSize: 14,
      fontWeight: pw.FontWeight.bold,
      color: PdfColor.fromHex('#636E72'),
    );
    final labelStyle = pw.TextStyle(
      fontSize: 10,
      color: PdfColor.fromHex('#636E72'),
    );
    final valueStyle = pw.TextStyle(
      fontSize: 16,
      fontWeight: pw.FontWeight.bold,
      color: PdfColor.fromHex('#2D3436'),
    );
    final bodyStyle = pw.TextStyle(
      fontSize: 11,
      color: PdfColor.fromHex('#2D3436'),
      lineSpacing: 4,
    );
    final dangerColor = PdfColor.fromHex('#E74C3C');
    final brandColor = PdfColor.fromHex('#8AB8A0');

    // ── Page 1: Summary ──────────────────────────────
    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(40),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Branded Header
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                color: brandColor,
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
                      color: PdfColor.fromHex('#2D3436'),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Executive Report — Generated ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      color: PdfColor.fromHex('#2D3436'),
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Executive Summary
            pw.Text('Executive Summary', style: headerStyle),
            pw.SizedBox(height: 12),
            pw.Text(
              'This report provides a data-driven overview of club performance '
              'and student engagement across the university platform. '
              'Key metrics are aggregated from approved events and '
              'registration records over the current semester.',
              style: bodyStyle,
            ),
            pw.SizedBox(height: 20),

            // KPI Row
            pw.Text('Key Performance Indicators', style: subHeaderStyle),
            pw.SizedBox(height: 12),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildKpiBox(
                  'Total Events',
                  '${data.totalEvents}',
                  labelStyle,
                  valueStyle,
                ),
                _buildKpiBox(
                  'Student Hours',
                  _formatHours(data.totalStudentHours),
                  labelStyle,
                  valueStyle,
                ),
                _buildKpiBox(
                  'Success Rate',
                  '${data.avgSuccessRate.round()}%',
                  labelStyle,
                  valueStyle,
                ),
                _buildKpiBox(
                  'Registrations',
                  '${data.totalRegistrations}',
                  labelStyle,
                  valueStyle,
                ),
              ],
            ),
            pw.SizedBox(height: 24),

            // Event Type Distribution Table
            pw.Text('Event Type Distribution', style: subHeaderStyle),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              cellStyle: pw.TextStyle(fontSize: 10),
              cellAlignment: pw.Alignment.centerLeft,
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#F0F0F0'),
              ),
              cellPadding: const pw.EdgeInsets.all(6),
              headers: ['Category', 'Events', '% of Total'],
              data: data.eventTypeDistribution.entries.map((e) {
                final total = data.totalEvents;
                final pct = total > 0 ? ((e.value / total) * 100).round() : 0;
                return [e.key, '${e.value}', '$pct%'];
              }).toList(),
            ),

            // At-Risk Alert
            if (data.atRiskClubs.isNotEmpty) ...[
              pw.SizedBox(height: 24),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: dangerColor),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'ACTION REQUIRED — At-Risk Clubs',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: dangerColor,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'The following clubs have health scores below 40 and '
                      'require administrative review to prevent inactivity:',
                      style: pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 6),
                    ...data.atRiskClubs.map(
                      (c) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 2),
                        child: pw.Text(
                          '•  ${c.clubName} — Score: ${c.displayScore}',
                          style: pw.TextStyle(fontSize: 10, color: dangerColor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    // ── Page 2: Club Health Rankings ──────────────────
    if (data.allClubResults.isNotEmpty) {
      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Club Health Rankings', style: headerStyle),
              pw.SizedBox(height: 6),
              pw.Text(
                'Ranked by composite health score (Recency 30%, '
                'Engagement 40%, Consistency 30%)',
                style: bodyStyle,
              ),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
                cellStyle: pw.TextStyle(fontSize: 10),
                cellAlignment: pw.Alignment.centerLeft,
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F0F0F0'),
                ),
                cellPadding: const pw.EdgeInsets.all(6),
                headers: ['#', 'Club', 'Score', 'Status'],
                data: data.allClubResults.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final r = entry.value;
                  return [
                    '$idx',
                    r.clubName,
                    '${r.displayScore}',
                    r.status.name.toUpperCase(),
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 24),

              // Monthly Engagement Table
              pw.Text('Monthly Attendance', style: subHeaderStyle),
              pw.SizedBox(height: 8),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
                cellStyle: pw.TextStyle(fontSize: 10),
                cellAlignment: pw.Alignment.centerLeft,
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F0F0F0'),
                ),
                cellPadding: const pw.EdgeInsets.all(6),
                headers: ['Month', 'Attendees'],
                data: data.monthlyAttendance.entries
                    .map((e) => [e.key, '${e.value}'])
                    .toList(),
              ),
            ],
          ),
        ),
      );
    }

    return doc.save();
  }

  static pw.Widget _buildKpiBox(
    String label,
    String value,
    pw.TextStyle labelStyle,
    pw.TextStyle valueStyle,
  ) {
    return pw.Container(
      width: 110,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#F8F9FA'),
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColor.fromHex('#E8EAED')),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(value, style: valueStyle),
          pw.SizedBox(height: 4),
          pw.Text(label, style: labelStyle),
        ],
      ),
    );
  }

  static String _formatHours(double hours) {
    if (hours >= 1000) return '${(hours / 1000).toStringAsFixed(1)}k hrs';
    return '${hours.round()} hrs';
  }
}
