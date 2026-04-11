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
import '../../../../core/services/app_messenger_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../admin/analytics/providers/club_health_providers.dart';
import '../../club_registry/providers/providers.dart';
import '../../club_registry/services/club_management_service.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/club_governance_modal.dart';
import '../widgets/governance_action_dialog.dart';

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
          onPressed: () => ref
              .read(dashboardNavigationProvider.notifier)
              .navigateTo(DashboardDestination.analytics),
          icon: const Icon(Icons.analytics_rounded, size: 18),
          label: const Text('View Analytics & Reports'),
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

  Future<void> _restoreSanctionedClub(
    BuildContext context,
    WidgetRef ref,
    SanctionedClubData data,
  ) async {
    final actionInput = await showGovernanceReasonDeadlineDialog(
      context: context,
      clubName: data.club.name,
      title: 'Restore Club',
      subtitle:
          'Provide governance justification and a recovery deadline before reactivating this sanctioned club.',
      reasonLabel: 'Restore reason',
      deadlineLabel: 'Expected recovery deadline',
      confirmLabel: 'Restore Club',
      confirmColor: AppColors.success,
    );

    if (actionInput == null) return;

    try {
      await ref
          .read(clubManagementServiceProvider)
          .restoreClub(
            clubId: data.club.id,
            clubName: data.club.name,
            restoreReason: actionInput.reason,
            recoveryDeadline: actionInput.recoveryDeadline,
          );
      _refreshGovernanceData(ref);
      if (!context.mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text('${data.club.name} restored successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text('Failed to restore ${data.club.name}: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _refreshGovernanceData(WidgetRef ref) {
    ref.invalidate(adminClubListProvider);
    ref.invalidate(clubHealthProvider);
    ref.invalidate(atRiskClubsProvider);
    ref.invalidate(sanctionedClubsProvider);
    ref.invalidate(clubRestoreFollowUpsProvider);
  }

  // ════════════════════════════════════════════════════════════
  // At-Risk Clubs Panel
  // ════════════════════════════════════════════════════════════

  Widget _buildAtRiskClubs(BuildContext context, WidgetRef ref) {
    final asyncAtRisk = ref.watch(atRiskClubsProvider);
    final asyncSanctioned = ref.watch(sanctionedClubsProvider);
    final asyncFollowUps = ref.watch(clubRestoreFollowUpsProvider);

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
                  'Action Required: At-Risk Clubs',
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
          const SizedBox(height: 4),
          Text(
            'Health risk and governance sanctions are tracked separately.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.65),
            ),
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
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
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
                children: atRisk.take(5).map((data) {
                  final statusColor = data.healthResult.status.name == 'ghost'
                      ? AppColors.danger
                      : AppColors.warning;
                  final daysInactive = data.lastEventDate != null
                      ? DateTime.now().difference(data.lastEventDate!).inDays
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
                          builder: (ctx) => ClubGovernanceModal(data: data),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                      color:
                                          daysInactive != null &&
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
                                    color: statusColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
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
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: (data.healthResult.score / 100)
                                          .clamp(0.0, 1.0),
                                      minHeight: 4,
                                      backgroundColor: statusColor.withValues(
                                        alpha: 0.12,
                                      ),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        statusColor.withValues(alpha: 0.7),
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
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: Theme.of(
              context,
            ).colorScheme.outline.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.gavel_rounded, size: 18, color: AppColors.info),
              const SizedBox(width: 8),
              Text(
                'Sanctioned Clubs Queue',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          asyncSanctioned.when(
            loading: () =>
                const _SkeletonLine(width: double.infinity, height: 72),
            error: (_, _) => TextButton.icon(
              onPressed: () => ref.invalidate(sanctionedClubsProvider),
              icon: const Icon(Icons.refresh_rounded, size: 14),
              label: const Text('Retry sanctioned queue'),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            ),
            data: (sanctioned) {
              if (sanctioned.isEmpty) {
                return Text(
                  'No sanctioned clubs pending restoration.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                );
              }

              return Column(
                children: sanctioned.take(4).map((entry) {
                  final status = entry.club.status.toLowerCase();
                  final statusColor = switch (status) {
                    'suspended' => AppColors.warning,
                    'ghost' => AppColors.danger,
                    _ => AppColors.info,
                  };
                  final healthLabel = entry.healthResult == null
                      ? 'Health unavailable'
                      : 'Health ${entry.healthResult!.displayScore}';
                  final lastEventLabel = entry.lastEventDate == null
                      ? 'No events recorded'
                      : 'Last event ${DateFormat('dd MMM yyyy').format(entry.lastEventDate!)}';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: statusColor.withValues(alpha: 0.06),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              entry.club.status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                color: statusColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.club.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$healthLabel · $lastEventLabel',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _restoreSanctionedClub(context, ref, entry),
                            icon: const Icon(Icons.restore_rounded, size: 14),
                            label: const Text('Restore'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 8),
          asyncFollowUps.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (followUps) {
              if (followUps.isEmpty) {
                return Text(
                  'No pending governance follow-up reviews.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                );
              }

              final overdueCount = followUps
                  .where((item) => item.isOverdue)
                  .length;
              final nextFollowUp = followUps.first;

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: overdueCount > 0
                      ? AppColors.warning.withValues(alpha: 0.08)
                      : AppColors.info.withValues(alpha: 0.08),
                ),
                child: Text(
                  overdueCount > 0
                      ? '$overdueCount governance follow-up review(s) overdue.'
                      : 'Next governance review: ${nextFollowUp.clubName} (${nextFollowUp.actionLabel}) on ${DateFormat('dd MMM yyyy').format(nextFollowUp.followUpReviewAt)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: overdueCount > 0
                        ? AppColors.warning
                        : AppColors.info,
                  ),
                ),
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
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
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
