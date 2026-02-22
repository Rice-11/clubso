/// Analytics Dashboard Screen.
///
/// Assembles chart widgets and KPI tiles into a full dashboard.
/// Includes "Generate Executive Report" button for PDF export.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/analytics_providers.dart';
import '../services/report_generator.dart';
import '../widgets/engagement_bar_chart.dart';
import '../widgets/impact_tiles.dart';
import '../widgets/participation_pie_chart.dart';

/// Analytics dashboard assembling all chart widgets.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(analyticsDataProvider);

    return asyncData.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: AppColors.danger),
            const SizedBox(height: 12),
            Text('Failed to load analytics: $err'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => ref.invalidate(analyticsDataProvider),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (data) => _buildDashboard(context, ref, data),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    WidgetRef ref,
    AnalyticsData data,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Row ────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Analytics & Reporting',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Data-driven insights · FR 5.3',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),

              // Refresh
              IconButton(
                onPressed: () => ref.invalidate(analyticsDataProvider),
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Refresh data',
              ),
              const SizedBox(width: 8),

              // Generate Report
              FilledButton.icon(
                onPressed: () => _generateReport(context, data),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
                label: const Text('Generate Executive Report'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── Impact Tiles ──────────────────────────────
          ImpactTiles(
            totalStudentHours: data.totalStudentHours,
            avgSuccessRate: data.avgSuccessRate,
            topClubName: data.topClubName,
            topClubScore: data.topClubScore,
          ),

          const SizedBox(height: 20),

          // ── Charts Row ────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pie Chart
              Expanded(
                child: ParticipationPieChart(
                  distribution: data.eventTypeDistribution,
                ),
              ),
              const SizedBox(width: 20),
              // Bar Chart
              Expanded(
                child: EngagementBarChart(
                  monthlyAttendance: data.monthlyAttendance,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── At-Risk Clubs Section ─────────────────────
          if (data.atRiskClubs.isNotEmpty) ...[
            _buildAtRiskSection(context, data),
          ],
        ],
      ),
    );
  }

  Widget _buildAtRiskSection(BuildContext context, AnalyticsData data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'At-Risk Clubs (${data.atRiskClubs.length})',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...data.atRiskClubs.map(
            (club) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Text(
                    '•  ${club.clubName}',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Score: ${club.displayScore}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _generateReport(BuildContext context, AnalyticsData data) {
    ReportGenerator.generateAndPreview(context, data);
  }
}
