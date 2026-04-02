/// Dashboard Overview Screen — Live Data Intelligence.
///
/// Replaces placeholder cards with real-time KPI cards powered
/// by Supabase streams, a monthly engagement bar chart, and a
/// "Generate Summary" report button.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/controllers/navigation_controller.dart';
import '../../../../core/models/audit_log_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../admin/analytics/providers/club_health_providers.dart';
import '../../../admin/reporting/services/report_generator_service.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/club_governance_modal.dart';

/// Overview dashboard with live KPI cards and engagement chart.
class DashboardOverviewScreen extends ConsumerWidget {
  const DashboardOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Page header: title + report CTA ──────────
              _buildPageHeader(context, ref),
              const SizedBox(height: 24),

              // ── KPI Impact Cards ──────────────────────────
              _buildKpiRow(context, ref),
              const SizedBox(height: 28),

              // ── Monthly Engagement Chart ──────────────────
              _buildEngagementSection(context, ref),
              const SizedBox(height: 24),

              // ── At-Risk Clubs + Recent Activity Row ───────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildAtRiskClubs(context, ref)),
                  const SizedBox(width: 20),
                  Expanded(child: _buildRecentAuditActivity(context, ref)),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // Page Header
  // ════════════════════════════════════════════════════════════

  Widget _buildPageHeader(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dashboard',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'University co-curricular activity overview',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: () => _showReportDialog(context, ref),
          icon: const Icon(Icons.summarize_rounded, size: 18),
          label: const Text('Generate Summary'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  // KPI Cards Row
  // ════════════════════════════════════════════════════════════

  Widget _buildKpiRow(BuildContext context, WidgetRef ref) {
    // Single provider → three derived AsyncValues; one RPC round-trip.
    final kpisAsync = ref.watch(dashboardKpisProvider);
    final totalClubs = kpisAsync.whenData((k) => k.totalClubs);
    final pendingEvents = kpisAsync.whenData((k) => k.pendingEvents);
    final totalStudents = kpisAsync.whenData((k) => k.totalStudents);

    return Row(
      children: [
        // Total Clubs
        Expanded(
          child: _KpiCard(
            asyncValue: totalClubs,
            title: 'Total Clubs',
            icon: Icons.groups_rounded,
            accentColor: AppColors.brand,
            onRetry: () => ref.invalidate(dashboardKpisProvider),
            onTap: () => ref
                .read(dashboardNavigationProvider.notifier)
                .navigateTo(DashboardDestination.clubRegistry),
          ),
        ),
        const SizedBox(width: 16),

        // Pending Events
        Expanded(
          child: _KpiCard(
            asyncValue: pendingEvents,
            title: 'Pending Events',
            icon: Icons.event_note_rounded,
            accentColor: AppColors.warning,
            onRetry: () => ref.invalidate(dashboardKpisProvider),
            onTap: () => ref
                .read(dashboardNavigationProvider.notifier)
                .navigateTo(DashboardDestination.eventQueue),
          ),
        ),
        const SizedBox(width: 16),

        // Total Students
        Expanded(
          child: _KpiCard(
            asyncValue: totalStudents,
            title: 'Total Students',
            icon: Icons.school_rounded,
            accentColor: AppColors.info,
            onRetry: () => ref.invalidate(dashboardKpisProvider),
          ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════
  // Engagement Chart Section
  // ════════════════════════════════════════════════════════════

  Widget _buildEngagementSection(BuildContext context, WidgetRef ref) {
    final asyncChart = ref.watch(engagementChartProvider);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Engagement',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Student registrations over the last 5 months',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => ref.invalidate(engagementChartProvider),
                icon: const Icon(Icons.refresh_rounded, size: 20),
                tooltip: 'Refresh chart',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Chart
          asyncChart.when(
            loading: () => _buildChartSkeleton(context),
            error: (err, _) => SizedBox(
              height: 320,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 36,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Failed to load chart: $err',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            data: (data) => _buildBarChart(context, data),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(BuildContext context, List<MonthlyEngagement> data) {
    if (data.every((m) => m.count == 0)) {
      return SizedBox(
        height: 320,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bar_chart_rounded,
                size: 48,
                color: AppColors.greyDark,
              ),
              const SizedBox(height: 8),
              Text(
                'No registration data yet',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    final maxY = data.fold<int>(0, (max, e) => e.count > max ? e.count : max);
    final ceiling = maxY > 0 ? (maxY * 1.3).ceilToDouble() : 10.0;
    final interval = (ceiling / 4).clamp(1.0, double.infinity);

    return SizedBox(
      height: 320,
      child: BarChart(
        BarChartData(
          maxY: ceiling,
          minY: 0,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (value) => FlLine(
              color: Theme.of(
                context,
              ).colorScheme.outline.withValues(alpha: 0.08),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              axisNameWidget: Text(
                'Student Registrations',
                style: TextStyle(fontSize: 10, color: AppColors.greyDark),
              ),
              axisNameSize: 20,
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  return Text(
                    value.toInt().toString(),
                    style: TextStyle(fontSize: 10, color: AppColors.greyDark),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= data.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      data[idx].label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.greyDark,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: data.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            // Most-recent bar gets full brand colour; prior bars are muted
            // so the eye is drawn to "now" without reading the x-axis labels.
            final isCurrentMonth = idx == data.length - 1;
            final barColor = isCurrentMonth
                ? AppColors.brand
                : AppColors.brand.withValues(alpha: 0.38);

            return BarChartGroupData(
              x: idx,
              barRods: [
                BarChartRodData(
                  toY: item.count.toDouble(),
                  width: 32,
                  color: barColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: ceiling,
                    color: AppColors.brand.withValues(alpha: 0.06),
                  ),
                ),
              ],
            );
          }).toList(),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIdx, rod, rodIdx) {
                return BarTooltipItem(
                  '${data[group.x].label}\n${rod.toY.toInt()} registrations',
                  const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChartSkeleton(BuildContext context) {
    return SizedBox(
      height: 320,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(
          5,
          (i) => _SkeletonBar(height: [180.0, 120.0, 240.0, 150.0, 210.0][i]),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // At-Risk Clubs Panel
  // ════════════════════════════════════════════════════════════

  Widget _buildAtRiskClubs(BuildContext context, WidgetRef ref) {
    final asyncAtRisk = ref.watch(atRiskClubsProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: AppColors.danger,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Action Required: Inactive Clubs',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () => ref
                    .read(dashboardNavigationProvider.notifier)
                    .navigateTo(DashboardDestination.clubHealth),
                child: Text(
                  'View All',
                  style: TextStyle(fontSize: 12, color: AppColors.brand),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          asyncAtRisk.when(
            loading: () =>
                const _SkeletonLine(width: double.infinity, height: 80),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 28,
                    color: AppColors.danger.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load at-risk clubs',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => ref.invalidate(atRiskClubsProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 14),
                    label: const Text('Retry', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            data: (atRisk) {
              if (atRisk.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 36,
                          color: AppColors.success,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'All clubs are healthy!',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: atRisk
                    .take(5)
                    .map((data) {
                      final statusColor = data.healthResult.status.name == 'ghost'
                          ? AppColors.danger
                          : AppColors.warning;
                      final daysInactive = data.lastEventDate != null
                          ? DateTime.now()
                              .difference(data.lastEventDate!)
                              .inDays
                          : null;
                      final daysLabel = daysInactive != null
                          ? '$daysInactive days inactive'
                          : 'No events on record';

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: InkWell(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) =>
                                  ClubGovernanceModal(data: data),
                            );
                          },
                          borderRadius: BorderRadius.circular(8),
                          hoverColor: statusColor.withValues(alpha: 0.05),
                          mouseCursor: SystemMouseCursors.click,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 7,
                              horizontal: 6,
                            ),
                            child: Row(
                              children: [
                                // Status pulse dot
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Club name + inactive days
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data.club.name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        daysLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: daysInactive != null &&
                                                  daysInactive > 60
                                              ? AppColors.danger
                                              : AppColors.greyDark,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Score badge + progress bar
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${data.healthResult.displayScore}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: statusColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    SizedBox(
                                      width: 56,
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(3),
                                        child: LinearProgressIndicator(
                                          value: (data.healthResult.score /
                                                  100)
                                              .clamp(0.0, 1.0),
                                          minHeight: 4,
                                          backgroundColor:
                                              statusColor.withValues(
                                                  alpha: 0.12),
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            statusColor.withValues(
                                                alpha: 0.7),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    })
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // Recent Audit Activity Feed
  // ════════════════════════════════════════════════════════════

  Widget _buildRecentAuditActivity(BuildContext context, WidgetRef ref) {
    final asyncAudit = ref.watch(recentAuditLogsProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, size: 20, color: AppColors.info),
              const SizedBox(width: 8),
              Text(
                'Recent Activity',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => ref
                    .read(dashboardNavigationProvider.notifier)
                    .navigateTo(DashboardDestination.auditLogs),
                child: Text(
                  'View All',
                  style: TextStyle(fontSize: 12, color: AppColors.brand),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          asyncAudit.when(
            loading: () =>
                const _SkeletonLine(width: double.infinity, height: 120),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 28,
                    color: AppColors.danger.withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load recent activity',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => ref.invalidate(recentAuditLogsProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 14),
                    label: const Text('Retry', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            data: (logs) {
              if (logs.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.inbox_rounded,
                          size: 36,
                          color: AppColors.greyDark,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No recent activity',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: logs
                    .map((log) => _buildAuditLogTile(context, log))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAuditLogTile(BuildContext context, AuditLogModel log) {
    final icon = _iconForEntity(log.targetEntity);
    final timeAgo = _formatRelativeTime(log.createdAt);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppColors.info),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.description.isNotEmpty
                      ? log.description
                      : log.actionType.replaceAll('_', ' '),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${log.adminName ?? 'System'} · $timeAgo',
                  style: TextStyle(fontSize: 11, color: AppColors.greyDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForEntity(String entity) {
    switch (entity) {
      case 'event':
        return Icons.event_rounded;
      case 'club':
        return Icons.groups_rounded;
      case 'system':
        return Icons.settings_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  String _formatRelativeTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }

  void _showReportDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) =>
          _ReportSelectionDialog(parentRef: ref, parentContext: context),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// KPI Card Widget
// ══════════════════════════════════════════════════════════════════

class _KpiCard extends StatelessWidget {
  final AsyncValue<int> asyncValue;
  final String title;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;
  final VoidCallback? onRetry;

  const _KpiCard({
    required this.asyncValue,
    required this.title,
    required this.icon,
    required this.accentColor,
    this.onTap,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accentColor.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Badge
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(height: 16),

              // Value
              asyncValue.when(
                loading: () => const _SkeletonLine(width: 60, height: 28),
                error: (_, _) => GestureDetector(
                  onTap: onRetry,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '—',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.refresh_rounded,
                        size: 14,
                        color: accentColor.withValues(alpha: 0.55),
                      ),
                    ],
                  ),
                ),
                data: (value) => Text(
                  _formatCount(value),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // Title
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return count.toString();
  }
}

// ══════════════════════════════════════════════════════════════════
// Skeleton Loaders
// ══════════════════════════════════════════════════════════════════

/// Shimmer line placeholder for loading states.
class _SkeletonLine extends StatefulWidget {
  final double width;
  final double height;

  const _SkeletonLine({required this.width, required this.height});

  @override
  State<_SkeletonLine> createState() => _SkeletonLineState();
}

class _SkeletonLineState extends State<_SkeletonLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * _controller.value, 0),
              end: Alignment(-1 + 2 * _controller.value + 1, 0),
              colors: [
                AppColors.grey,
                AppColors.grey.withValues(alpha: 0.4),
                AppColors.grey,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Shimmer bar for chart skeleton.
class _SkeletonBar extends StatefulWidget {
  final double height;

  const _SkeletonBar({required this.height});

  @override
  State<_SkeletonBar> createState() => _SkeletonBarState();
}

class _SkeletonBarState extends State<_SkeletonBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 32,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
            gradient: LinearGradient(
              begin: Alignment(0, -1 + 2 * _controller.value),
              end: Alignment(0, -1 + 2 * _controller.value + 1),
              colors: [
                AppColors.grey,
                AppColors.grey.withValues(alpha: 0.4),
                AppColors.grey,
              ],
            ),
          ),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// Report Selection Dialog
// ══════════════════════════════════════════════════════════════════

class _ReportSelectionDialog extends ConsumerWidget {
  final WidgetRef parentRef;
  final BuildContext parentContext;

  const _ReportSelectionDialog({
    required this.parentRef,
    required this.parentContext,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.brand.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.summarize_rounded,
                      color: AppColors.brand,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Generate Report',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Select a report type to generate',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Executive Summary (enabled)
              _ReportOptionTile(
                icon: Icons.assessment_rounded,
                title: 'Executive Summary',
                subtitle:
                    'KPI overview, engagement trends, and club health rankings',
                enabled: true,
                onTap: () async {
                  Navigator.of(context).pop();
                  try {
                    await ReportGeneratorService.generateExecutiveSummary(
                      parentContext,
                      parentRef,
                    );
                  } catch (e) {
                    if (parentContext.mounted) {
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(
                          content: Text('❌ Error generating report: $e'),
                          backgroundColor: Theme.of(
                            parentContext,
                          ).colorScheme.error,
                        ),
                      );
                    }
                  }
                },
              ),
              const SizedBox(height: 10),

              // Club Health Report (enabled)
              _ReportOptionTile(
                icon: Icons.monitor_heart_rounded,
                title: 'Club Health Report',
                subtitle: 'Detailed health scores and risk analysis',
                enabled: true,
                onTap: () async {
                  Navigator.of(context).pop();
                  try {
                    await ReportGeneratorService.generateClubHealthReport(
                      parentContext,
                      parentRef,
                    );
                  } catch (e) {
                    if (parentContext.mounted) {
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(
                          content: Text('❌ Error generating report: $e'),
                          backgroundColor: Theme.of(
                            parentContext,
                          ).colorScheme.error,
                        ),
                      );
                    }
                  }
                },
              ),
              const SizedBox(height: 10),

              // Event Analytics (enabled)
              _ReportOptionTile(
                icon: Icons.event_available_rounded,
                title: 'Event Analytics',
                subtitle: 'Event performance and attendance breakdown',
                enabled: true,
                onTap: () async {
                  Navigator.of(context).pop();
                  try {
                    await ReportGeneratorService.generateEventAnalytics(
                      parentContext,
                      parentRef,
                    );
                  } catch (e) {
                    if (parentContext.mounted) {
                      ScaffoldMessenger.of(parentContext).showSnackBar(
                        SnackBar(
                          content: Text('❌ Error generating report: $e'),
                          backgroundColor: Theme.of(
                            parentContext,
                          ).colorScheme.error,
                        ),
                      );
                    }
                  }
                },
              ),

              const SizedBox(height: 16),

              // Cancel button
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback? onTap;

  const _ReportOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final opacity = enabled ? 1.0 : 0.45;

    return Opacity(
      opacity: opacity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.outline.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: enabled
                      ? AppColors.brand
                      : colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  enabled ? Icons.arrow_forward_ios : Icons.lock_outline,
                  size: 16,
                  color: enabled
                      ? colorScheme.onSurface.withValues(alpha: 0.4)
                      : colorScheme.onSurface.withValues(alpha: 0.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
