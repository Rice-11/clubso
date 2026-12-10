import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/user_directory_provider.dart';

class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    final color = _colorForRole(role);
    final icon = _iconForRole(role);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            roleLabel(role),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  static Color _colorForRole(String role) => switch (role) {
        'super_admin' => AppColors.award,
        'club_admin'  => AppColors.info,
        _             => AppColors.brand,
      };

  static IconData _iconForRole(String role) => switch (role) {
        'super_admin' => Icons.star_rounded,
        'club_admin'  => Icons.admin_panel_settings_rounded,
        _             => Icons.school_rounded,
      };
}

class RoleDot extends StatelessWidget {
  const RoleDot({super.key, required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    final color = switch (role) {
      'super_admin' => AppColors.award,
      'club_admin'  => AppColors.info,
      _             => AppColors.brand,
    };
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class RoleFilterChip extends StatelessWidget {
  const RoleFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.primary;

    return GestureDetector(
      onTap: onSelected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? effectiveColor.withValues(alpha: 0.12)
              : theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? effectiveColor.withValues(alpha: 0.5)
                : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? effectiveColor
                : theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

class ChangeRoleButton extends StatelessWidget {
  const ChangeRoleButton({
    super.key,
    required this.entry,
    required this.onRoleSelected,
  });

  final UserDirectoryEntry entry;
  final ValueChanged<String> onRoleSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Change role',
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: onRoleSelected,
      itemBuilder: (_) => kAssignableRoles
          .where((r) => r != entry.role)
          .map(
            (r) => PopupMenuItem<String>(
              value: r,
              child: Row(
                children: [
                  RoleDot(role: r),
                  const SizedBox(width: 10),
                  Text(roleLabel(r), style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          )
          .toList(),
      child: OutlinedButton.icon(
        onPressed: null, // PopupMenuButton handles taps.
        icon: const Icon(Icons.swap_horiz_rounded, size: 16,
            color: AppColors.info),
        label: const Text(
          'Change Role',
          style: TextStyle(fontSize: 13, color: AppColors.info),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          disabledForegroundColor: AppColors.info,
          side: const BorderSide(color: AppColors.info, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}

class SuperAdminBadge extends StatelessWidget {
  const SuperAdminBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.award.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.award.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.star_rounded, size: 14, color: AppColors.award),
          SizedBox(width: 5),
          Text(
            'Super Admin',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.award,
            ),
          ),
        ],
      ),
    );
  }
}
