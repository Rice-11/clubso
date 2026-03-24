import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewListTiles extends StatelessWidget {
  const PreviewListTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: dsAppBar('List Tiles'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Section 1: Navigational tile ──────────────────────────────
          DsSection(
            'Navigational',
            rules: [
              'Leading: CircleAvatar — brandLight bg, brandDark icon',
              'Trailing: chevron_right always for navigation',
              'contentPadding: EdgeInsets.symmetric(horizontal: 4)',
            ],
          ),
          DsLightSurface(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.brandLight,
                      child: Icon(
                        Icons.group_outlined,
                        size: 18,
                        color: AppColors.brandDark,
                      ),
                    ),
                    title: Text(
                      'Club Members',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '48 active members',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.grey),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.brandLight,
                      child: Icon(
                        Icons.event_outlined,
                        size: 18,
                        color: AppColors.brandDark,
                      ),
                    ),
                    title: Text(
                      'Upcoming Events',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '3 this week',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.grey),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.brandLight,
                      child: Icon(
                        Icons.description_outlined,
                        size: 18,
                        color: AppColors.brandDark,
                      ),
                    ),
                    title: Text(
                      'Club Documents',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Constitution · Reports',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          DsDarkSurface(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          AppColors.greyDark.withValues(alpha: 0.3),
                      child: Icon(
                        Icons.group_outlined,
                        size: 18,
                        color: AppColors.grey,
                      ),
                    ),
                    title: Text(
                      'Club Members',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                    subtitle: Text(
                      '48 active members',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.grey),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          AppColors.greyDark.withValues(alpha: 0.3),
                      child: Icon(
                        Icons.event_outlined,
                        size: 18,
                        color: AppColors.grey,
                      ),
                    ),
                    title: Text(
                      'Upcoming Events',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                    subtitle: Text(
                      '3 this week',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.grey),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          AppColors.greyDark.withValues(alpha: 0.3),
                      child: Icon(
                        Icons.description_outlined,
                        size: 18,
                        color: AppColors.grey,
                      ),
                    ),
                    title: Text(
                      'Club Documents',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                    subtitle: Text(
                      'Constitution · Reports',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Section 2: Letter avatar tile ─────────────────────────────
          DsSection(
            'Letter avatar',
            rules: [
              'Initials: first letter of first + last name only — e.g. "Ahmad Razif" → "AR"',
            ],
          ),
          DsLightSurface(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.brandLight,
                      child: Text(
                        'AR',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                    ),
                    title: Text(
                      'Ahmad Razif',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'President · CS Year 3',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.grey),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.brandLight,
                      child: Text(
                        'SK',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                    ),
                    title: Text(
                      'Sarah Kim',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Vice President · IS Year 2',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Section 3: Action-only tile ───────────────────────────────
          DsSection(
            'Action-only',
            rules: [
              'No trailing icon — no navigation implied',
              'Used for in-place actions like toggling a setting',
            ],
          ),
          DsLightSurface(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.brandLight,
                      child: Icon(
                        Icons.notifications_outlined,
                        size: 18,
                        color: AppColors.brandDark,
                      ),
                    ),
                    title: Text(
                      'Push notifications',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    trailing: Switch(
                      value: true,
                      onChanged: (_) {},
                      activeThumbColor: AppColors.brand,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.grey),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.brandLight,
                      child: Icon(
                        Icons.dark_mode_outlined,
                        size: 18,
                        color: AppColors.brandDark,
                      ),
                    ),
                    title: Text(
                      'Dark mode',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    trailing: Switch(
                      value: false,
                      onChanged: (_) {},
                      activeThumbColor: AppColors.brand,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Section 4: Destructive tile ───────────────────────────────
          DsSection(
            'Destructive',
            rules: [
              'delete_outline trailing icon',
              'Text and icon both AppColors.danger',
              'No leading CircleAvatar — danger tiles are visually distinct',
            ],
          ),
          DsLightSurface(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: Icon(Icons.logout, color: AppColors.danger),
                    title: Text(
                      'Leave club',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                    trailing: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.danger,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.grey),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    leading: Icon(Icons.block, color: AppColors.danger),
                    title: Text(
                      'Remove member',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                      ),
                    ),
                    trailing: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
