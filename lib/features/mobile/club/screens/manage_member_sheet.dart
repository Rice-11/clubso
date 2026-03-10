library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/club_membership_model.dart';
import '../repositories/club_repository.dart';
import '../../profile/repositories/profile_repository.dart';

class ManageMemberSheet extends ConsumerStatefulWidget {
  const ManageMemberSheet({
    super.key,
    required this.membership,
    required this.clubId,
    required this.viewerRole,
  });

  final ClubMembershipModel membership;
  final String clubId;

  /// The role of the user opening this sheet — used to gate C13/C16.
  final MembershipRole viewerRole;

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
      // Spec C5/C15: Presidents and VPs must have 2FA — enable it automatically.
      if (newRole.isLeadership) {
        await ProfileRepository.instance.set2FAEnabled(
          profileId: widget.membership.profileId,
          enabled: true,
        );
      }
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

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text(
          'Remove ${widget.membership.memberName ?? 'this member'} from the club?',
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = widget.membership.role;
    final viewer = widget.viewerRole;

    // C13: only president can promote/demote
    final canChangeRole = viewer == MembershipRole.president;
    // C16: cannot remove the president; C13-adjacent: only president/VP can remove
    final canRemove =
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

          // C16: Remove — President/VP only, not for president members
          if (canRemove) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading ? null : _remove,
                icon: const Icon(Icons.person_remove_outlined),
                label: const Text('Remove from Club'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
              ),
            ),
          ],

          // If viewer has no actions available (shouldn't normally open this sheet)
          if (!canChangeRole && !canRemove) ...[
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
