/// Admin Club Action Screen.
///
/// Full-page governance view for a specific at-risk or ghost club.
/// Navigated to from [ClubHealthScreen] (both sidebar and standalone variants)
/// by clicking any club card. Shows the full health breakdown and the three
/// governance actions — Mark Ghost, Deactivate, Restore — as large inline
/// action tiles that execute immediately without a modal.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../dashboard/widgets/governance_action_dialog.dart';
import '../../analytics/providers/analytics_providers.dart';
import '../../club_registry/providers/providers.dart';
import '../../club_registry/services/club_management_service.dart';
import '../providers/club_health_providers.dart';

/// Full-page action screen for a flagged club.
///
/// Loads its data from [atRiskClubsProvider] by matching [clubId].
/// If the club has since been restored to healthy status it shows a
/// "no longer flagged" state rather than crashing.
class AdminClubActionScreen extends ConsumerWidget {
  final String clubId;

  const AdminClubActionScreen({super.key, required this.clubId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(atRiskClubsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Health Monitor',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed(RouteNames.adminHealth);
            }
          },
        ),
        title: const _AppBarTitle(),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(atRiskClubsProvider),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: asyncData.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: AppColors.danger),
              const SizedBox(height: 12),
              Text(
                'Failed to load club data:\n$err',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => ref.invalidate(atRiskClubsProvider),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (clubs) {
          final filtered = clubs.where((c) => c.healthResult.clubId == clubId);
          if (filtered.isEmpty) return _buildNotFound(context);
          return _ClubActionBody(clubData: filtered.first);
        },
      ),
    );
  }

  Widget _buildNotFound(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 56,
              color: AppColors.success,
            ),
            const SizedBox(height: 16),
            Text(
              'Club no longer flagged',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'This club may have been restored to healthy status\nor deactivated since you last viewed the list.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => context.goNamed(RouteNames.adminHealth),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to Health Monitor'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── App bar title ─────────────────────────────────────────────────────────────

class _AppBarTitle extends StatelessWidget {
  const _AppBarTitle();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Club Action',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(
          'Governance & health breakdown',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

// ── Main body — stateful for per-action loading state ─────────────────────────

class _ClubActionBody extends ConsumerStatefulWidget {
  final AtRiskClubData clubData;

  const _ClubActionBody({required this.clubData});

  @override
  ConsumerState<_ClubActionBody> createState() => _ClubActionBodyState();
}

class _ClubActionBodyState extends ConsumerState<_ClubActionBody> {
  static const Set<String> _sanctionedStatuses = {
    'inactive',
    'ghost',
    'suspended',
  };

  String? _submittingAction;

  Future<void> _handleAction(String action) async {
    if (_submittingAction != null) return;
    setState(() => _submittingAction = action);

    // Capture navigator & messenger BEFORE any async gap so we never
    // access BuildContext after the widget might be unmounted.
    final messenger = ScaffoldMessenger.of(context);

    try {
      final service = ref.read(clubManagementServiceProvider);
      final club = widget.clubData.club;

      switch (action) {
        case 'recovery_plan':
          final input = await showGovernanceReasonDeadlineDialog(
            context: context,
            clubName: club.name,
            title: 'Create recovery plan',
            subtitle:
                'Set a concrete plan to recover this active low-health club.',
            confirmLabel: 'Save Plan',
            confirmColor: AppColors.brand,
          );
          if (input == null || !mounted) return;
          await service.createRecoveryPlan(
            clubId: club.id,
            clubName: club.name,
            reason: input.reason,
            recoveryDeadline: input.recoveryDeadline,
          );
          break;
        case 'monitor':
          await service.acknowledgeAndMonitor(
            clubId: club.id,
            clubName: club.name,
          );
          break;
        case 'active':
          final input = await showGovernanceReasonDeadlineDialog(
            context: context,
            clubName: club.name,
            title: 'Restore club',
            subtitle:
                'Restore is only valid for sanctioned clubs. '
                'Provide reason and deadline for accountability.',
            confirmLabel: 'Restore',
            confirmColor: AppColors.success,
            reasonLabel: 'Restore reason',
          );
          if (input == null || !mounted) return;
          await service.restoreClub(
            clubId: club.id,
            clubName: club.name,
            restoreReason: input.reason,
            recoveryDeadline: input.recoveryDeadline,
          );
          break;
      }

      if (!mounted) return;

      final message = switch (action) {
        'recovery_plan' => 'Recovery plan saved for ${club.name}.',
        'monitor'       => 'Monitoring acknowledged for ${club.name}.',
        'active'        => '${club.name} restored to active status.',
        _               => '${club.name} updated successfully.',
      };

      // Defer all invalidations + snackbar to the next frame so no
      // InheritedElement is deactivated while still having dependents.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.invalidate(atRiskClubsProvider);
        ref.invalidate(sanctionedClubsProvider);
        ref.invalidate(clubRestoreFollowUpsProvider);
        ref.invalidate(adminClubListProvider);
        ref.invalidate(adminClubRegistryPageProvider);
        ref.invalidate(clubHealthProvider);
        ref.invalidate(analyticsDataProvider);

        messenger.showSnackBar(
          SnackBar(
            content: Text('✅ $message'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submittingAction = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hr = widget.clubData.healthResult;
    final operationalStatus = widget.clubData.club.status.toLowerCase();
    final isSanctionedClub = _sanctionedStatuses.contains(operationalStatus);
    final scoreColor = _scoreColor(hr.status);
    final delta = hr.scoreDelta;
    final deltaText = '${delta > 0 ? '+' : ''}${delta.round()}';
    final deltaColor = switch (delta) {
      > 0 => AppColors.success,
      < 0 => AppColors.danger,
      _ => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
    };

    final eventsCount = hr.displayEventsCount;
    final membersCount = hr.currentMembersCount;
    final postsCount = hr.currentPostsCount;

    final lastActive = widget.clubData.lastEventDate != null
        ? _formatDate(widget.clubData.lastEventDate!)
        : 'No events on record';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Identity hero ────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scoreColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scoreColor.withValues(alpha: 0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Large score ring
                SizedBox(
                  width: 80,
                  height: 80,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: (hr.score / 100).clamp(0.0, 1.0),
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        backgroundColor: scoreColor.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${hr.displayScore}',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: scoreColor,
                              height: 1,
                            ),
                          ),
                          Text(
                            '/100',
                            style: TextStyle(
                              fontSize: 9,
                              color: scoreColor.withValues(alpha: 0.6),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 20),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hr.clubName,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: scoreColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          hr.status.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scoreColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Last active: $lastActive',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Previous ${hr.previousDisplayScore} · '
                        'Current ${hr.currentDisplayScore} · Δ $deltaText',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: deltaColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── Health breakdown section ──────────────────
          _SectionLabel('CURRENT SEMESTER BREAKDOWN'),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              children: [
                _BreakdownRow(
                  icon: Icons.event_rounded,
                  label: 'Events',
                  current: eventsCount,
                  target: HealthScoreResult.eventsTarget,
                  color: scoreColor,
                ),
                _RowDivider(),
                _BreakdownRow(
                  icon: Icons.people_rounded,
                  label: 'Members',
                  current: membersCount,
                  target: HealthScoreResult.membersTarget,
                  color: scoreColor,
                ),
                _RowDivider(),
                _BreakdownRow(
                  icon: Icons.article_rounded,
                  label: 'Posts',
                  current: postsCount,
                  target: HealthScoreResult.postsTarget,
                  color: scoreColor,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── Governance actions ────────────────────────
          _SectionLabel(
            isSanctionedClub
                ? 'SANCTIONED RESTORE WORKFLOW'
                : 'RECOVERY WORKFLOW',
          ),
          const SizedBox(height: 4),
          Text(
            isSanctionedClub
                ? 'This club is sanctioned. Restore requires reason and deadline.'
                : 'Low health on an active club needs recovery planning, not restore.',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 14),
          if (isSanctionedClub) ...[
            _GovernanceActionTile(
              icon: Icons.settings_backup_restore_rounded,
              label: 'Restore to Active',
              description:
                  'Restore sanctioned club with a mandatory reason and recovery deadline.',
              color: AppColors.success,
              isLoading: _submittingAction == 'active',
              disabled: _submittingAction != null,
              onTap: () => _handleAction('active'),
            ),
          ] else ...[
            _GovernanceActionTile(
              icon: Icons.assignment_turned_in_rounded,
              label: 'Create Recovery Plan',
              description:
                  'Record the remediation plan and target deadline for this club.',
              color: AppColors.brand,
              isLoading: _submittingAction == 'recovery_plan',
              disabled: _submittingAction != null,
              onTap: () => _handleAction('recovery_plan'),
            ),
            const SizedBox(height: 10),
            _GovernanceActionTile(
              icon: Icons.visibility_rounded,
              label: 'Acknowledge & Monitor',
              description:
                  'Keep operational status unchanged and monitor progress.',
              color: AppColors.info,
              isLoading: _submittingAction == 'monitor',
              disabled: _submittingAction != null,
              onTap: () => _handleAction('monitor'),
            ),
          ],
        ],
      ),
    );
  }

  static Color _scoreColor(HealthStatus status) => switch (status) {
    HealthStatus.healthy => AppColors.success,
    HealthStatus.atRisk => AppColors.warning,
    HealthStatus.ghost => AppColors.danger,
  };

  static String _formatDate(DateTime date) {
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

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
      ),
    );
  }
}

// ── Breakdown row (icon + label + bar + current/target) ───────────────────────

class _BreakdownRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final int current;
  final int target;
  final Color color;

  const _BreakdownRow({
    required this.icon,
    required this.label,
    required this.current,
    required this.target,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;

    return Row(
      children: [
        Icon(icon, size: 16, color: color.withValues(alpha: 0.6)),
        const SizedBox(width: 10),
        SizedBox(
          width: 62,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(
                color.withValues(alpha: 0.7),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 46,
          child: Text(
            '$current/$target',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Row divider ───────────────────────────────────────────────────────────────

class _RowDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.07),
      ),
    );
  }
}

// ── Large governance action tile ──────────────────────────────────────────────

class _GovernanceActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final bool isLoading;
  final bool disabled;
  final VoidCallback onTap;

  const _GovernanceActionTile({
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    required this.isLoading,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOpacity = disabled && !isLoading ? 0.45 : 1.0;

    return Opacity(
      opacity: effectiveOpacity,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        hoverColor: color.withValues(alpha: 0.06),
        mouseCursor: disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(12),
            color: color.withValues(alpha: 0.05),
          ),
          child: Row(
            children: [
              // Icon circle
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: isLoading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: color,
                        ),
                      )
                    : Icon(icon, color: color, size: 22),
              ),

              const SizedBox(width: 16),

              // Label + description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.55),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: color.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
