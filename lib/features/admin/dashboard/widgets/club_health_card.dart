/// Club Health Card widget for the Admin Health Monitor.
///
/// Two interaction zones:
///   • Top section (InkWell) — entire row navigates to the club action page.
///   • Bottom action strip  — Mark Ghost / Deactivate / Restore execute inline.
///
/// Layout (top row, four columns):
///   Left   — Circular score ring, colour-coded to health status
///   Middle — Club name + status badge + last active date
///   Right  — Current semester progress against targets (3/40/10)
///   Edge   — Static chevron hint (non-interactive)
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/services/app_messenger_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../analytics/providers/analytics_providers.dart';
import '../../analytics/providers/club_health_providers.dart';
import '../../club_registry/providers/providers.dart';
import '../../club_registry/services/club_management_service.dart';
import 'governance_action_dialog.dart';

/// Fully interactive club health card.
///
/// Accepts [AtRiskClubData] so it can display the last-active date alongside
/// the three scored health pillars, and execute governance actions inline.
class ClubHealthCard extends ConsumerStatefulWidget {
  final AtRiskClubData club;

  const ClubHealthCard({super.key, required this.club});

  @override
  ConsumerState<ClubHealthCard> createState() => _ClubHealthCardState();
}

class _ClubHealthCardState extends ConsumerState<ClubHealthCard> {
  static const Set<String> _sanctionedStatuses = {
    'inactive',
    'ghost',
    'suspended',
  };

  /// Which action is currently executing — null when idle.
  String? _submittingAction;

  Future<void> _handleAction(String action) async {
    if (_submittingAction != null) return; // prevent concurrent calls
    setState(() => _submittingAction = action);

    try {
      final service = ref.read(clubManagementServiceProvider);
      final club = widget.club.club;

      switch (action) {
        case 'recovery_plan':
          final input = await showGovernanceReasonDeadlineDialog(
            context: context,
            clubName: club.name,
            title: 'Create recovery plan',
            subtitle:
                'Capture the remediation plan for this low-health active club.',
            confirmLabel: 'Save Plan',
            confirmColor: AppColors.brand,
          );
          if (input == null) return;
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
                'Restore is only for sanctioned clubs. Provide reason and '
                'recovery deadline for accountability.',
            confirmLabel: 'Restore',
            confirmColor: AppColors.success,
            reasonLabel: 'Restore reason',
          );
          if (input == null) return;
          await service.restoreClub(
            clubId: club.id,
            clubName: club.name,
            restoreReason: input.reason,
            recoveryDeadline: input.recoveryDeadline,
          );
          break;
      }

      if (mounted) {
        // Defer invalidations to the next frame so they don't fire while the
        // governance dialog is still in its exit animation — prevents the
        // _dependents.isEmpty assertion in InheritedElement.debugDeactivated.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.invalidate(atRiskClubsProvider);
          ref.invalidate(sanctionedClubsProvider);
          ref.invalidate(clubRestoreFollowUpsProvider);
          ref.invalidate(adminClubListProvider);
          ref.invalidate(adminClubRegistryPageProvider);
          ref.invalidate(clubHealthProvider);
          ref.invalidate(analyticsDataProvider);
        });

        final message = switch (action) {
          'recovery_plan' =>
            'Recovery plan saved for ${widget.club.club.name}.',
          'monitor' => 'Monitoring acknowledged for ${widget.club.club.name}.',
          'active' => '${widget.club.club.name} restored to active status.',
          _ => '${widget.club.club.name} updated successfully.',
        };
        AppMessengerService.showSnackBar(
          SnackBar(
            content: Text('✅ $message'),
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
        AppMessengerService.showSnackBar(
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
    final hr = widget.club.healthResult;
    final statusColor = _colorForStatus(hr.status);
    final delta = hr.scoreDelta;
    final deltaText = '${delta > 0 ? '+' : ''}${delta.round()}';
    final deltaColor = switch (delta) {
      > 0 => AppColors.success,
      < 0 => AppColors.danger,
      _ => Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
    };
    final lastActive = widget.club.lastEventDate != null
        ? _formatDate(widget.club.lastEventDate!)
        : 'Unknown';

    final eventsCount = hr.displayEventsCount;
    final membersCount = hr.currentMembersCount;
    final postsCount = hr.currentPostsCount;

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: statusColor.withValues(alpha: 0.22)),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ══════════════════════════════════════════════
          // TOP SECTION — clickable, navigates to detail
          // ══════════════════════════════════════════════
          InkWell(
            onTap: () => context.pushNamed(
              RouteNames.adminClubAction,
              pathParameters: {'id': hr.clubId},
            ),
            hoverColor: statusColor.withValues(alpha: 0.05),
            mouseCursor: SystemMouseCursors.click,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // ── Circular score ring ────────────────
                  _ScoreRing(
                    score: hr.score,
                    displayScore: hr.displayScore,
                    color: statusColor,
                  ),

                  const SizedBox(width: 16),

                  // ── Club identity ──────────────────────
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hr.clubName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                              ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                hr.status.label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor,
                                ),
                              ),
                            ),
                            Text(
                              'Last active: $lastActive',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.45),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Prev ${hr.previousDisplayScore} · '
                          'Current ${hr.currentDisplayScore} · Δ $deltaText',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: deltaColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 14),

                  // ── Current semester target breakdown ───
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _HealthFactor(
                          icon: Icons.event_rounded,
                          label: 'Events',
                          current: eventsCount,
                          target: HealthScoreResult.eventsTarget,
                          color: statusColor,
                        ),
                        const SizedBox(height: 5),
                        _HealthFactor(
                          icon: Icons.people_rounded,
                          label: 'Members',
                          current: membersCount,
                          target: HealthScoreResult.membersTarget,
                          color: statusColor,
                        ),
                        const SizedBox(height: 5),
                        _HealthFactor(
                          icon: Icons.article_rounded,
                          label: 'Posts',
                          current: postsCount,
                          target: HealthScoreResult.postsTarget,
                          color: statusColor,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 4),

                  // ── Chevron hint ───────────────────────
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.25),
                  ),
                ],
              ),
            ),
          ),

          // ══════════════════════════════════════════════
          // BOTTOM SECTION — inline governance actions
          // ══════════════════════════════════════════════
          Divider(
            height: 1,
            thickness: 1,
            color: statusColor.withValues(alpha: 0.12),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: _buildContextualActions(
                clubStatus: widget.club.club.status,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Returns governance actions based on operational status.
  List<Widget> _buildContextualActions({required String clubStatus}) {
    final actions =
        <
          ({
            IconData icon,
            String label,
            String description,
            Color color,
            String actionKey,
          })
        >[];

    if (_sanctionedStatuses.contains(clubStatus.toLowerCase())) {
      actions.add((
        icon: Icons.settings_backup_restore_rounded,
        label: 'Restore',
        description: 'Reactivate sanctioned club',
        color: AppColors.success,
        actionKey: 'active',
      ));
    } else {
      actions.add((
        icon: Icons.assignment_turned_in_rounded,
        label: 'Create Recovery Plan',
        description: 'Set reason and deadline',
        color: AppColors.brand,
        actionKey: 'recovery_plan',
      ));
      actions.add((
        icon: Icons.visibility_rounded,
        label: 'Acknowledge & Monitor',
        description: 'Track without status change',
        color: AppColors.info,
        actionKey: 'monitor',
      ));
    }

    final widgets = <Widget>[];
    for (var i = 0; i < actions.length; i++) {
      final a = actions[i];
      if (i > 0) widgets.add(const SizedBox(width: 8));
      widgets.add(
        Expanded(
          child: _ActionButton(
            icon: a.icon,
            label: a.label,
            description: a.description,
            color: a.color,
            isLoading: _submittingAction == a.actionKey,
            disabled: _submittingAction != null,
            onTap: () => _handleAction(a.actionKey),
          ),
        ),
      );
    }
    return widgets;
  }

  static Color _colorForStatus(HealthStatus status) => switch (status) {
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

// ── Circular score ring ────────────────────────────────────────────────────────

class _ScoreRing extends StatelessWidget {
  final double score;
  final int displayScore;
  final Color color;

  const _ScoreRing({
    required this.score,
    required this.displayScore,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 60,
      height: 60,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: (score / 100).clamp(0.0, 1.0),
            strokeWidth: 5.5,
            strokeCap: StrokeCap.round,
            backgroundColor: color.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          Text(
            '$displayScore',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Health factor row (icon + label + bar + current/target) ───────────────────

class _HealthFactor extends StatelessWidget {
  final IconData icon;
  final String label;
  final int current;
  final int target;
  final Color color;

  const _HealthFactor({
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
        Icon(icon, size: 11, color: color.withValues(alpha: 0.55)),
        const SizedBox(width: 4),
        SizedBox(
          width: 46,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 4,
              backgroundColor: color.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(
                color.withValues(alpha: 0.65),
              ),
            ),
          ),
        ),
        const SizedBox(width: 5),
        SizedBox(
          width: 36,
          child: Text(
            '$current/$target',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color.withValues(alpha: 0.8),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Inline governance action button ───────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final bool isLoading;
  final bool disabled;
  final VoidCallback onTap;

  const _ActionButton({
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
    final effectiveOpacity = disabled && !isLoading ? 0.4 : 1.0;

    return Opacity(
      opacity: effectiveOpacity,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: color.withValues(alpha: 0.06),
        mouseCursor: disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  isLoading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: color,
                          ),
                        )
                      : Icon(icon, size: 16, color: color),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.45),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
