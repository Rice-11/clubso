/// User Directory Row — virtualized, hover-aware row for the user table.
///
/// Extracted from `user_role_management_screen.dart` to reduce file size.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/user_directory_provider.dart';
import 'role_widgets.dart';

/// Single row in the user directory list.
///
/// Uses [MouseRegion] to reveal action buttons on hover — a web-native
/// affordance that reduces visual clutter in the resting state.
/// [_dateFormat] is [static final] — allocated once, not per-row.
class UserDirectoryRow extends StatefulWidget {
  const UserDirectoryRow({
    super.key,
    required this.entry,
    required this.isSuperAdmin,
    required this.isAdmin,
    required this.isSelf,
    required this.onRoleSelected,
    required this.onAssignClubRole,
  });

  final UserDirectoryEntry entry;
  final bool isSuperAdmin;
  final bool isAdmin;
  final bool isSelf;
  final ValueChanged<String> onRoleSelected;
  final VoidCallback onAssignClubRole;

  static final _dateFormat = DateFormat('dd MMM yyyy');

  @override
  State<UserDirectoryRow> createState() => _UserDirectoryRowState();
}

class _UserDirectoryRowState extends State<UserDirectoryRow> {
  bool _hovered = false;

  /// Deterministic background colour for the initials avatar derived from
  /// the user's name hash — consistent across sessions.
  Color _avatarColor(ThemeData theme) {
    final palette = [
      AppColors.brand,
      AppColors.info,
      AppColors.warning,
      AppColors.success,
      AppColors.danger,
      AppColors.award,
    ];
    final hash = widget.entry.displayName.codeUnits.fold(0, (a, b) => a + b);
    return palette[hash % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canChangeRole = widget.isSuperAdmin && !widget.isSelf;
    final canAssignClubRole = widget.isAdmin && !widget.isSelf;

    final initials = widget.entry.displayName.isNotEmpty
        ? widget.entry.displayName
            .trim()
            .split(' ')
            .take(2)
            .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
            .join()
        : '?';

    final avatarBg = _avatarColor(theme);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        color: _hovered
            ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
            : Colors.transparent,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outlineVariant
                    .withValues(alpha: 0.25),
              ),
            ),
          ),
          child: SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  // ── Initials avatar ─────────────────────────
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: avatarBg.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: avatarBg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // ── User name + email ──────────────────────
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.entry.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.entry.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // ── Current Role ───────────────────────────
                  Expanded(
                    flex: 3,
                    child: RoleBadge(role: widget.entry.role),
                  ),

                  // ── Joined ─────────────────────────────────
                  SizedBox(
                    width: 120,
                    child: Text(
                      widget.entry.createdAt != null
                          ? UserDirectoryRow._dateFormat
                              .format(widget.entry.createdAt!.toLocal())
                          : '—',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      ),
                    ),
                  ),

                  // ── Actions (revealed on hover) ────────────
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: _hovered ? 1.0 : 0.0,
                    child: SizedBox(
                      width: 192,
                      child: widget.isSelf
                          ? Tooltip(
                              message: 'You cannot change your own role',
                              child: Chip(
                                label: const Text(
                                  'You',
                                  style: TextStyle(fontSize: 11),
                                ),
                                backgroundColor: theme
                                    .colorScheme.surfaceContainerHighest,
                                side: BorderSide.none,
                                padding: EdgeInsets.zero,
                              ),
                            )
                          : (canChangeRole || canAssignClubRole)
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (canChangeRole) ...[
                                      ChangeRoleButton(
                                        entry: widget.entry,
                                        onRoleSelected:
                                            widget.onRoleSelected,
                                      ),
                                      if (canAssignClubRole)
                                        const SizedBox(width: 6),
                                    ],
                                    if (canAssignClubRole)
                                      Tooltip(
                                        message: 'Assign club role',
                                        child: OutlinedButton(
                                          onPressed: widget.onAssignClubRole,
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.all(7),
                                            minimumSize:
                                                const Size(34, 34),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            side: BorderSide(
                                              color: theme
                                                  .colorScheme.outlineVariant,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.group_add_rounded,
                                            size: 15,
                                          ),
                                        ),
                                      ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
