/// Assign Club Role Dialog.
///
/// Extracted from `user_role_management_screen.dart` to reduce file size.
library;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/club_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../mobile/club/providers/club_registry_providers.dart';
import '../providers/user_directory_provider.dart';

/// Dialog for assigning a user a role within a specific club.
///
/// Loads the active club list via [adminClubListProvider] and lets the
/// admin pick a club + role. Upserts a [club_memberships] row, so
/// existing members get their role updated rather than duplicated.
class AssignClubRoleDialog extends ConsumerStatefulWidget {
  const AssignClubRoleDialog({super.key, required this.entry});

  final UserDirectoryEntry entry;

  @override
  ConsumerState<AssignClubRoleDialog> createState() =>
      _AssignClubRoleDialogState();
}

class _AssignClubRoleDialogState
    extends ConsumerState<AssignClubRoleDialog> {
  ClubModel? _selectedClub;
  String _selectedRole = 'member';
  bool _isSubmitting = false;
  String? _errorMessage;

  static const _clubRoles = [
    ('member', 'Member'),
    ('committee', 'Committee'),
    ('treasurer', 'Treasurer'),
    ('secretary', 'Secretary'),
    ('vice_president', 'Vice President'),
    ('president', 'President'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubsAsync = ref.watch(adminClubListProvider);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.group_add_rounded, color: AppColors.brand, size: 26),
          const SizedBox(width: 10),
          const Text('Assign Club Role'),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Error Banner ──────────────────────────────
            if (_errorMessage != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_rounded,
                      color: theme.colorScheme.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── User Summary ──────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.brand.withValues(alpha: 0.15),
                    child: Text(
                      widget.entry.displayName.isNotEmpty
                          ? widget.entry.displayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.entry.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          widget.entry.email,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Club Dropdown ─────────────────────────────
            clubsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (e, _) => Text(
                'Failed to load clubs: $e',
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 13,
                ),
              ),
              data: (clubs) {
                final active = clubs
                    .where((c) => c.status == 'active')
                    .toList();
                return DropdownButtonFormField<ClubModel>(
                  initialValue: _selectedClub,
                  decoration: InputDecoration(
                    labelText: 'Select Club *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.groups_rounded),
                    isDense: true,
                  ),
                  hint: const Text('Choose a club...'),
                  items: active
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            c.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedClub = v),
                );
              },
            ),

            const SizedBox(height: 16),

            // ── Role Dropdown ─────────────────────────────
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: InputDecoration(
                labelText: 'Club Role *',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                prefixIcon: const Icon(Icons.badge_rounded),
                isDense: true,
              ),
              items: _clubRoles
                  .map(
                    (r) => DropdownMenuItem(
                      value: r.$1,
                      child: Text(r.$2),
                    ),
                  )
                  .toList(),
              onChanged: (v) =>
                  setState(() => _selectedRole = v ?? 'committee'),
            ),

            const SizedBox(height: 8),

            // ── Info Note ─────────────────────────────────
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'If this user is already a member of the selected club, '
                    'their role will be updated.',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _isSubmitting ? null : _handleSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.white,
          ),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(_isSubmitting ? 'Assigning...' : 'Assign Role'),
        ),
      ],
    );
  }

  Future<void> _handleSubmit() async {
    if (_selectedClub == null) {
      setState(() => _errorMessage = 'Please select a club.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await UserDirectoryService.instance.assignClubRole(
        profileId: widget.entry.id,
        clubId: _selectedClub!.id,
        clubName: _selectedClub!.name,
        role: _selectedRole,
      );

      if (mounted) {
        final roleMatch =
            _clubRoles.firstWhereOrNull((r) => r.$1 == _selectedRole);
        final roleLabel = roleMatch?.$2 ?? _selectedRole;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.white,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${widget.entry.displayName} assigned as $roleLabel '
                    'in ${_selectedClub!.name}.',
                  ),
                ),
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
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }
}
