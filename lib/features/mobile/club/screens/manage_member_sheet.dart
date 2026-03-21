library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../notification/models/notification_model.dart';
import '../../notification/repositories/notification_repository.dart';
import '../models/club_membership_model.dart';
import '../repositories/club_repository.dart';

class ManageMemberSheet extends ConsumerStatefulWidget {
  const ManageMemberSheet({
    super.key,
    required this.membership,
    required this.clubId,
    required this.clubName,
    required this.viewerRole,
    required this.viewerProfileId,
  });

  final ClubMembershipModel membership;
  final String clubId;
  final String clubName;

  /// The role of the user opening this sheet — used to gate C13/C16.
  final MembershipRole viewerRole;
  final String viewerProfileId;

  @override
  ConsumerState<ManageMemberSheet> createState() => _ManageMemberSheetState();
}

class _ManageMemberSheetState extends ConsumerState<ManageMemberSheet> {
  bool _isLoading = false;

  Future<void> _changeRole(MembershipRole newRole) async {
    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.updateMemberRole(
        membershipId: widget.membership.id,
        newRole: newRole,
      );
      if (mounted) {
        AppToast.showSuccess(
          context,
          '${widget.membership.memberName ?? 'Member'} promoted to ${newRole.displayName}',
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to update role');
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _kick() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text(
          'Remove ${widget.membership.memberName ?? 'this member'} from the club? '
          'They can re-apply later.',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => ctx.pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.removeMember(widget.membership.id);
      if (mounted) {
        AppToast.showSuccess(context, 'Member removed');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to remove member');
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _suspend() async {
    final result = await showModalBottomSheet<_SuspendResult>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SuspendFormSheet(
        memberName: widget.membership.memberName ?? 'this member',
      ),
    );
    if (result == null) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.suspendMember(
        membershipId: widget.membership.id,
        reason: result.reason,
        until: result.until,
        actionBy: widget.viewerProfileId,
      );

      // Send notification to the suspended member
      NotificationRepository.instance.sendNotification(
        recipientProfileId: widget.membership.profileId,
        type: NotificationType.memberSuspended,
        title: 'Membership Suspended',
        body: 'You have been suspended from ${widget.clubName} '
            'until ${DateFormat('d MMM yyyy').format(result.until)}. '
            'Reason: ${result.reason}',
        referenceId: widget.clubId,
        referenceType: 'club',
      ).ignore();

      if (mounted) {
        AppToast.showSuccess(context, 'Member suspended');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to suspend member');
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _ban() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _BanFormSheet(
        memberName: widget.membership.memberName ?? 'this member',
      ),
    );
    if (result == null) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.banMember(
        membershipId: widget.membership.id,
        reason: result,
        actionBy: widget.viewerProfileId,
      );

      // Send notification to the banned member
      NotificationRepository.instance.sendNotification(
        recipientProfileId: widget.membership.profileId,
        type: NotificationType.memberBanned,
        title: 'Banned from Club',
        body: 'You have been permanently banned from ${widget.clubName}. '
            'Reason: $result',
        referenceId: widget.clubId,
        referenceType: 'club',
      ).ignore();

      if (mounted) {
        AppToast.showSuccess(context, 'Member banned');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to ban member');
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = widget.membership.role;
    final viewer = widget.viewerRole;

    // C13: only president can promote/demote
    final canChangeRole = viewer == MembershipRole.president;
    // C16: cannot remove the president; C13-adjacent: only president/VP can remove
    final canManage =
        viewer.isLeadership &&
        widget.membership.role != MembershipRole.president;

    // Exclude current role and president (president requires transfer flow)
    final promotableRoles = MembershipRole.values
        .where((r) => r != current && r != MembershipRole.president)
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.membership.memberName ?? 'Member',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Current role: ${current.displayName}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.pushNamed(
                    RouteNames.publicProfile,
                    pathParameters: {'id': widget.membership.profileId},
                  );
                },
                icon: const Icon(Icons.person_outline, size: 16),
                label: const Text('View Profile'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brand,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
              ),
            ],
          ),

          // C13: Change Role — President only
          if (canChangeRole) ...[
            const SizedBox(height: 16),
            Text(
              'Change Role',
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: promotableRoles.map((role) {
                return OutlinedButton(
                  onPressed: _isLoading ? null : () => _changeRole(role),
                  child: Text(role.displayName),
                );
              }).toList(),
            ),
          ],

          // Actions: Suspend, Ban, Remove
          if (canManage) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Actions',
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 8),
            // Suspend
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : _suspend,
                icon: const Icon(Icons.pause_circle_outline),
                label: const Text('Suspend Member'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Ban
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : _ban,
                icon: const Icon(Icons.block),
                label: const Text('Ban from Club'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Kick (remove)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : _kick,
                icon: const Icon(Icons.person_remove_outlined),
                label: const Text('Remove from Club'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.greyDark,
                ),
              ),
            ),
          ],

          // If viewer has no actions available
          if (!canChangeRole && !canManage) ...[
            const SizedBox(height: 16),
            Text(
              'You do not have permission to manage this member.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Suspend form ──────────────────────────────────────────────────────────────

class _SuspendResult {
  const _SuspendResult({required this.reason, required this.until});
  final String reason;
  final DateTime until;
}

class _SuspendFormSheet extends StatefulWidget {
  const _SuspendFormSheet({required this.memberName});
  final String memberName;

  @override
  State<_SuspendFormSheet> createState() => _SuspendFormSheetState();
}

class _SuspendFormSheetState extends State<_SuspendFormSheet> {
  final _reasonController = TextEditingController();
  int _durationDays = 7;

  static const _durations = [
    (3, '3 days'),
    (7, '1 week'),
    (14, '2 weeks'),
    (30, '1 month'),
    (90, '3 months'),
  ];

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final until = DateTime.now().add(Duration(days: _durationDays));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Suspend ${widget.memberName}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'The member will be notified and can appeal through the club page.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Duration',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _durations.map((d) {
              final selected = _durationDays == d.$1;
              return ChoiceChip(
                label: Text(d.$2),
                selected: selected,
                onSelected: (_) => setState(() => _durationDays = d.$1),
                selectedColor: AppColors.warning.withValues(alpha: 0.2),
              );
            }).toList(),
          ),
          const SizedBox(height: 4),
          Text(
            'Until ${DateFormat('d MMM yyyy').format(until)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Reason *',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Explain why the member is being suspended…',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _reasonController.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(
                        context,
                        _SuspendResult(
                          reason: _reasonController.text.trim(),
                          until: until,
                        ),
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.warning,
                foregroundColor: AppColors.black,
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text('Suspend Member'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Ban form ──────────────────────────────────────────────────────────────────

class _BanFormSheet extends StatefulWidget {
  const _BanFormSheet({required this.memberName});
  final String memberName;

  @override
  State<_BanFormSheet> createState() => _BanFormSheetState();
}

class _BanFormSheetState extends State<_BanFormSheet> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Ban ${widget.memberName}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'This is permanent. The member will not be able to rejoin or apply to this club.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Reason *',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Explain why the member is being banned…',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _reasonController.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(
                        context,
                        _reasonController.text.trim(),
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: AppColors.white,
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text('Ban Permanently'),
            ),
          ),
        ],
      ),
    );
  }
}
