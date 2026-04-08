/// Dashboard Sidebar Navigation Component.
///
/// Custom column-based sidebar that replicates the Material 3 NavigationRail
/// appearance while supporting a visual divider between the primary group
/// (Dashboard → Live Feed) and the secondary group
/// (Reporting → Provision).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/controllers/navigation_controller.dart';
import 'package:clubso/core/theme/theme.dart';

// ── Destination metadata ───────────────────────────────────────────────────

class _NavDestData {
  const _NavDestData({
    required this.dest,
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final DashboardDestination dest;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const _kPrimaryGroup = [
  _NavDestData(
    dest: DashboardDestination.overview,
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
    label: 'Dashboard',
  ),
  _NavDestData(
    dest: DashboardDestination.clubRegistry,
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups,
    label: 'Club Registry',
  ),
  _NavDestData(
    dest: DashboardDestination.eventQueue,
    icon: Icons.event_outlined,
    selectedIcon: Icons.event,
    label: 'Event Queue',
  ),
  _NavDestData(
    dest: DashboardDestination.activeEvents,
    icon: Icons.event_available_outlined,
    selectedIcon: Icons.event_available,
    label: 'Active Events',
  ),
  _NavDestData(
    dest: DashboardDestination.safetyCenter,
    icon: Icons.shield_outlined,
    selectedIcon: Icons.shield,
    label: 'Safety Center',
  ),
  _NavDestData(
    dest: DashboardDestination.clubHealth,
    icon: Icons.favorite_outlined,
    selectedIcon: Icons.favorite,
    label: 'Club Health',
  ),
  _NavDestData(
    dest: DashboardDestination.liveFeed,
    icon: Icons.feed_outlined,
    selectedIcon: Icons.feed,
    label: 'Live Feed',
  ),
];

const _kSecondaryGroup = [
  _NavDestData(
    dest: DashboardDestination.auditLogs,
    icon: Icons.history_outlined,
    selectedIcon: Icons.history,
    label: 'Audit Logs',
  ),
  _NavDestData(
    dest: DashboardDestination.analytics,
    icon: Icons.analytics_outlined,
    selectedIcon: Icons.analytics,
    label: 'Analytics',
  ),
  _NavDestData(
    dest: DashboardDestination.userManagement,
    icon: Icons.manage_accounts_outlined,
    selectedIcon: Icons.manage_accounts,
    label: 'Users',
  ),
  _NavDestData(
    dest: DashboardDestination.provisionAdmin,
    icon: Icons.person_add_outlined,
    selectedIcon: Icons.person_add,
    label: 'Provision',
  ),
];

// ── Sidebar widget ─────────────────────────────────────────────────────────

/// Sidebar navigation for the admin dashboard.
class DashboardSidebar extends ConsumerWidget {
  const DashboardSidebar({super.key});

  static const double _kWidth = 80.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(dashboardNavigationProvider);
    final navigationController =
        ref.read(dashboardNavigationProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    final selectedDest = navigationState.currentDestination;

    Widget buildItem(_NavDestData data) => _SidebarItem(
          data: data,
          isSelected: selectedDest == data.dest,
          onTap: () => navigationController.navigateTo(data.dest),
        );

    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return Container(
      width: _kWidth,
      color: colorScheme.surfaceContainer,
      child: Column(
        children: [
          // ── Logo header ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24.0),
            child: Icon(
              Icons.admin_panel_settings,
              size: 40,
              color: colorScheme.primary,
            ),
          ),

          // ── Primary group (Dashboard → Club Health) ──────────────────
          for (final data in _kPrimaryGroup) buildItem(data),

          // ── Group divider ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Divider(
              thickness: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),

          // ── Secondary group (Audit Logs → Provision) ─────────────────
          for (final data in _kSecondaryGroup) buildItem(data),

          // ── Bottom spacer + theme toggle ──────────────────────────────
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 20.0),
            child: _ThemeToggleButton(isDark: isDark),
          ),
        ],
      ),
    );
  }
}

// ── Theme toggle button ────────────────────────────────────────────────────

class _ThemeToggleButton extends ConsumerWidget {
  const _ThemeToggleButton({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      preferBelow: false,
      child: InkWell(
        onTap: () => ref.read(themeModeProvider.notifier).toggle(),
        customBorder: const CircleBorder(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    RotationTransition(turns: anim, child: child),
                child: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  key: ValueKey(isDark),
                  size: 20,
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isDark ? 'Light' : 'Dark',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Individual nav item ────────────────────────────────────────────────────

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.data,
    required this.isSelected,
    required this.onTap,
  });

  final _NavDestData data;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Widget iconWidget = Icon(
      isSelected ? data.selectedIcon : data.icon,
      size: 24,
      color: isSelected
          ? colorScheme.onSecondaryContainer
          : colorScheme.onSurfaceVariant,
    );

    return InkWell(
      onTap: onTap,
      customBorder: const RoundedRectangleBorder(),
      child: SizedBox(
        width: DashboardSidebar._kWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.secondaryContainer
                    : colorScheme.secondaryContainer.withValues(alpha: 0.0),
                borderRadius: BorderRadius.circular(16),
              ),
              child: iconWidget,
            ),
            const SizedBox(height: 4),
            Text(
              data.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
