/// Analytics & Reports Hub.
///
/// Consolidated screen combining analytics dashboard with PDF export functionality.
/// Three report templates (Executive, Club Health, Event Analytics) available via
/// sticky export toolbar.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../reporting/providers/reporting_providers.dart';
import '../../reporting/services/report_generator_service.dart';
import '../providers/analytics_providers.dart';
import '../providers/club_health_providers.dart';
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
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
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
                          'Analytics & Reports',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Data-driven insights · FR 5.3',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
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
                ],
              ),

              const SizedBox(height: 20),

              // ── Export Toolbar ────────────────────────────
              _ExportToolbar(ref: ref),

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
                  // Donut Chart
                  Expanded(
                    child: ParticipationPieChart(
                      distribution: data.eventTypeDistribution,
                      allTimeTotal: data.totalEventsAllTime,
                      includedEventStatuses: data.includedEventStatuses,
                      reportingWindowMonths: data.reportingWindowMonths,
                    ),
                  ),
                  const SizedBox(width: 20),
                  // Spline Line Chart
                  Expanded(
                    child: EngagementBarChart(
                      monthlyAttendance: data.monthlyAttendance,
                      reportingWindowMonths: data.reportingWindowMonths,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── At-Risk Clubs Summary (max 5) ─────────────
              if (data.atRiskClubs.isNotEmpty) ...[
                _buildAtRiskSection(context, data),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAtRiskSection(BuildContext context, AnalyticsData data) {
    final total = data.atRiskClubs.length;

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
          // Header with "View All" affordance
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Action Required: Inactive Clubs ($total)',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => context.goNamed(RouteNames.adminHealth),
                icon: Icon(
                  Icons.open_in_full_rounded,
                  size: 14,
                  color: AppColors.danger,
                ),
                label: Text(
                  'View All',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Show max 5 lowest-scoring clubs
          const _AtRiskClubsTable(limit: 5),
        ],
      ),
    );
  }
}

// ── Export Toolbar ────────────────────────────────────────────────────────────

/// Sticky toolbar for exporting three report templates.
///
/// Replaces the old standalone Reporting screen. All three templates are
/// accessible directly from the Analytics dashboard for better UX.
class _ExportToolbar extends ConsumerWidget {
  const _ExportToolbar({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Export PDFs',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final template in ReportTemplate.values)
                _ExportButton(template: template, ref: ref),
            ],
          ),
        ],
      ),
    );
  }
}

/// Individual export button for a report template.
class _ExportButton extends ConsumerStatefulWidget {
  const _ExportButton({required this.template, required this.ref});

  final ReportTemplate template;
  final WidgetRef ref;

  @override
  ConsumerState<_ExportButton> createState() => _ExportButtonState();
}

class _ExportButtonState extends ConsumerState<_ExportButton> {
  bool _isLoading = false;

  void _handleExport(BuildContext context, WidgetRef ref) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      switch (widget.template) {
        case ReportTemplate.executiveSummary:
          await ReportGeneratorService.generateExecutiveSummary(context, ref);
        case ReportTemplate.clubHealth:
          await ReportGeneratorService.generateClubHealthReport(context, ref);
        case ReportTemplate.eventAnalytics:
          await ReportGeneratorService.generateEventAnalytics(context, ref);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.white),
                const SizedBox(width: 12),
                Text('${widget.template.displayName} generated.'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate report: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: _isLoading ? null : () => _handleExport(context, ref),
      icon: _isLoading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(
                  Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            )
          : Text(widget.template.icon, style: const TextStyle(fontSize: 18)),
      label: Text(widget.template.displayName),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: AppColors.white,
        disabledBackgroundColor: AppColors.brand.withValues(alpha: 0.4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// ── At-Risk Clubs Summary Table ───────────────────────────────────────────────

/// Compact at-risk clubs table for the Analytics dashboard.
///
/// Shows up to [limit] clubs sorted by health score ascending (worst first).
/// Fetches enriched data (including last event date) from [atRiskClubsProvider].
class _AtRiskClubsTable extends ConsumerWidget {
  /// Maximum number of rows to display. Null = show all.
  final int? limit;

  const _AtRiskClubsTable({this.limit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(atRiskClubsProvider);

    return asyncData.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (err, stack) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Could not load club details.'),
      ),
      data: (clubs) => _buildTable(context, clubs),
    );
  }

  Widget _buildTable(BuildContext context, List<AtRiskClubData> clubs) {
    if (clubs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No at-risk clubs at this time.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    // Sort worst-first (lowest score at top)
    final sorted = [...clubs]
      ..sort((a, b) => a.healthResult.score.compareTo(b.healthResult.score));
    final displayed = limit != null ? sorted.take(limit!).toList() : sorted;
    final hiddenCount = sorted.length - displayed.length;

    final headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
    );

    return Column(
      children: [
        // Table header
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 2, right: 2),
          child: Row(
            children: [
              Expanded(flex: 3, child: Text('CLUB NAME', style: headerStyle)),
              Expanded(flex: 2, child: Text('LAST ACTIVE', style: headerStyle)),
              Expanded(
                flex: 2,
                child: Text('HEALTH SCORE', style: headerStyle),
              ),
              const SizedBox(width: 44),
            ],
          ),
        ),
        Divider(
          color: AppColors.danger.withValues(alpha: 0.18),
          height: 1,
          thickness: 1,
        ),
        const SizedBox(height: 4),
        ...displayed.map((club) => _buildRow(context, club)),
        // Footer note when rows are truncated
        if (hiddenCount > 0) ...[
          const SizedBox(height: 8),
          Divider(color: AppColors.danger.withValues(alpha: 0.1), height: 1),
          const SizedBox(height: 8),
          Text(
            '+ $hiddenCount more club${hiddenCount == 1 ? '' : 's'} — tap "View All" for the full list.',
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.45),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRow(BuildContext context, AtRiskClubData club) {
    final isGhost = club.healthResult.status == HealthStatus.ghost;
    final scoreColor = isGhost ? AppColors.danger : AppColors.warning;
    final lastActive = club.lastEventDate != null
        ? _formatDate(club.lastEventDate!)
        : 'No events';

    return InkWell(
      onTap: () => context.pushNamed(
        RouteNames.adminClubAction,
        pathParameters: {'id': club.healthResult.clubId},
      ),
      hoverColor: scoreColor.withValues(alpha: 0.05),
      mouseCursor: SystemMouseCursors.click,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        child: Row(
          children: [
            // Club Name
            Expanded(
              flex: 3,
              child: Text(
                club.healthResult.clubName,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Last Active
            Expanded(
              flex: 2,
              child: Text(
                lastActive,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ),
            // Health Score badge
            Expanded(
              flex: 2,
              child: Container(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${club.healthResult.displayScore} · ${club.healthResult.status.label}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scoreColor,
                    ),
                  ),
                ),
              ),
            ),
            // Static chevron hint
            SizedBox(
              width: 44,
              child: Icon(
                Icons.chevron_right_rounded,
                color: scoreColor.withValues(alpha: 0.5),
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
