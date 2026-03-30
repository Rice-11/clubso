import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_change_password.dart';
import 'preview_notification_prefs.dart';

class PreviewSettings extends StatefulWidget {
  const PreviewSettings({super.key});

  @override
  State<PreviewSettings> createState() => _PreviewSettingsState();
}

class _PreviewSettingsState extends State<PreviewSettings> {
  bool _is2FAEnabled = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Sign Out'),
                  content: const Text('Are you sure you want to sign out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                      ),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
              shape: const StadiumBorder(),
              minimumSize: const Size.fromHeight(50),
            ),
          ),
        ),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),

          // ── Account ──────────────────────────────────────────────────────
          _SectionHeader(label: 'Account'),
          _SettingsTile(
            icon: Icons.person_outline,
            label: 'Edit Profile',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.lock_outline,
            label: 'Change Password',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PreviewChangePassword(),
              ),
            ),
          ),
          _SettingsTile(
            icon: Icons.notifications_outlined,
            label: 'Notification Preferences',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PreviewNotificationPrefs(),
              ),
            ),
          ),

          const Divider(height: 32),

          // ── Security ─────────────────────────────────────────────────────
          _SectionHeader(label: 'Security'),
          SwitchListTile(
            secondary: Icon(
              Icons.verified_user_outlined,
              color: _is2FAEnabled ? AppColors.brand : AppColors.greyDark,
            ),
            title: const Text('Two-Factor Authentication'),
            subtitle: Text(
              _is2FAEnabled
                  ? 'A verification code is required on every login.'
                  : 'Add an extra layer of security to your account.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            value: _is2FAEnabled,
            activeThumbColor: AppColors.brand,
            onChanged: (enabled) => setState(() => _is2FAEnabled = enabled),
          ),

          const Divider(height: 32),
          _SectionHeader(label: 'About'),
          _SettingsTile(
            icon: Icons.info_outline,
            label: 'App Version',
            trailing: Text(
              '1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            onTap: null,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.greyDark,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.greyDark),
      title: Text(label),
      trailing:
          trailing ??
          (onTap != null
              ? const Icon(Icons.chevron_right, color: AppColors.greyDark)
              : null),
      onTap: onTap,
    );
  }
}
