library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/services/services.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/pulse_loading_button.dart';
import '../../club/providers/providers.dart';
import '../../event/providers/providers.dart';
import '../providers/profile_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profileState = ref.watch(profileProvider);
    final profile = profileState.profile;

    // Show 2FA toggle errors as toast.
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: AppFilledButton(
            onPressed: () async {
              final confirmed = await showModalBottomSheet<bool>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Theme.of(context).colorScheme.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                builder: (ctx) => Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.grey,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Sign Out',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Are you sure you want to sign out?',
                        style: Theme.of(ctx)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.greyDark),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: PulseLoadingButton(
                              text: 'Sign Out',
                              successText: '',
                              failureText: '',
                              backgroundColor: AppColors.danger,
                              foregroundColor: AppColors.white,
                              onPressed: () async {
                                ctx.pop(true);
                                return true;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: PulseLoadingButton(
                              text: 'Cancel',
                              successText: '',
                              failureText: '',
                              backgroundColor: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                              foregroundColor: Theme.of(ctx).colorScheme.onSurface,
                              onPressed: () async {
                                ctx.pop(false);
                                return true;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
              if (confirmed == true) {
                // Clear cached per-user provider state before signing out
                // so a subsequent login with a different account starts fresh.
                ref.invalidate(myClubsProvider);
                ref.invalidate(discoverClubsProvider);
                ref.invalidate(discoverEventsProvider);
                await SupabaseService.signOut();
                if (context.mounted) context.goNamed(RouteNames.login);
              }
            },
            backgroundColor: AppColors.danger,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.logout),
                SizedBox(width: 8),
                Text('Sign Out'),
              ],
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
            onTap: () => context.pushNamed(RouteNames.editProfile),
          ),
          _SettingsTile(
            icon: Icons.lock_outline,
            label: 'Change Password',
            onTap: () => context.pushNamed(RouteNames.changePassword),
          ),
          _SettingsTile(
            icon: Icons.notifications_outlined,
            label: 'Notification Preferences',
            onTap: () => context.pushNamed(RouteNames.notificationPrefs),
          ),

          const Divider(height: 32),

          // ── Security ─────────────────────────────────────────────────────
          _SectionHeader(label: 'Security'),
          SwitchListTile(
            secondary: Icon(
              Icons.verified_user_outlined,
              color: profile?.is2FAEnabled == true
                  ? AppColors.brand
                  : AppColors.greyDark,
            ),
            title: const Text('Two-Factor Authentication'),
            subtitle: Text(
              profile?.is2FAEnabled == true
                  ? 'A verification code is required on every login.'
                  : 'Add an extra layer of security to your account.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            value: profile?.is2FAEnabled ?? false,
            activeThumbColor: AppColors.brand,
            onChanged: profileState.isLoading || profile == null
                ? null
                : (enabled) async {
                    final ok = await ref
                        .read(profileProvider.notifier)
                        .toggle2FA(enabled: enabled);
                    if (ok && context.mounted) {
                      AppToast.showSuccess(
                        context,
                        enabled
                            ? '2FA enabled — your account is more secure.'
                            : '2FA disabled.',
                      );
                    }
                  },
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
