/// Dashboard Sidebar Navigation Component.
///
/// Custom column-based sidebar that collapses to icon-only (68 px) at rest
/// and expands to show labels on hover (200 px).  The
/// OverflowBox + ClipRect + AnimatedContainer pattern means every item is
/// always laid out at the full expanded width — the parent clips reveal the
/// labels during the animation without per-item state.
library;

import 'package:flutter/foundation.dart';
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
    dest: DashboardDestination.transferRequests,
    icon: Icons.swap_horiz_outlined,
    selectedIcon: Icons.swap_horiz,
    label: 'Transfer Requests',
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
  _NavDestData(
    dest: DashboardDestination.uiCatalogue,
    icon: Icons.palette_outlined,
    selectedIcon: Icons.palette,
    label: 'UI Kit',
  ),
];

// ── Layout constants ───────────────────────────────────────────────────────

const double dashboardSidebarCollapsedWidth = 68.0;
const double dashboardSidebarExpandedWidth = 200.0;
const Duration _kAnimDuration = Duration(milliseconds: 220);

// ── Sidebar widget ─────────────────────────────────────────────────────────

/// Sidebar navigation for the admin dashboard.
class DashboardSidebar extends ConsumerStatefulWidget {
  const DashboardSidebar({super.key});

  @override
  ConsumerState<DashboardSidebar> createState() => _DashboardSidebarState();
}

class _DashboardSidebarState extends ConsumerState<DashboardSidebar> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final navigationState = ref.watch(dashboardNavigationProvider);
    final navigationController = ref.read(dashboardNavigationProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final selectedDest = navigationState.currentDestination;

    Widget buildItem(_NavDestData data) => _SidebarItem(
      data: data,
      isSelected: selectedDest == data.dest,
      isExpanded: _isExpanded,
      onTap: () => navigationController.navigateTo(data.dest),
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _isExpanded = true),
      onExit: (_) => setState(() => _isExpanded = false),
      child: ClipRect(
        child: AnimatedContainer(
          duration: _kAnimDuration,
          curve: Curves.easeInOut,
          width: _isExpanded
              ? dashboardSidebarExpandedWidth
              : dashboardSidebarCollapsedWidth,
          color: colorScheme.surfaceContainer,
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: dashboardSidebarExpandedWidth,
            child: SizedBox(
              width: dashboardSidebarExpandedWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Logo header ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 20,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.admin_panel_settings,
                            size: 32,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedOpacity(
                          opacity: _isExpanded ? 1.0 : 0.0,
                          duration: _kAnimDuration,
                          child: Text(
                            'Admin',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Primary group (Dashboard → Live Feed) ────────────────
                  for (final data in _kPrimaryGroup) buildItem(data),

                  // ── Group divider ────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Divider(
                      thickness: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),

                  // ── Secondary group (Audit Logs → UI Kit) ────────────────
                  for (final data in _kSecondaryGroup)
                    if (kDebugMode ||
                        data.dest != DashboardDestination.uiCatalogue)
                      buildItem(data),

                  // ── Bottom spacer + theme toggle ─────────────────────────
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _ThemeToggleItem(
                      isDark: isDark,
                      isExpanded: _isExpanded,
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

// ── Theme toggle item ──────────────────────────────────────────────────────

class _ThemeToggleItem extends ConsumerWidget {
  const _ThemeToggleItem({required this.isDark, required this.isExpanded});

  final bool isDark;
  final bool isExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      preferBelow: false,
      child: InkWell(
        onTap: () => ref.read(themeModeProvider.notifier).toggle(),
        customBorder: const RoundedRectangleBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 32,
                  child: Center(
                    child: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 22,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedOpacity(
                  opacity: isExpanded ? 1.0 : 0.0,
                  duration: _kAnimDuration,
                  child: Text(
                    isDark ? 'Light Mode' : 'Dark Mode',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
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
    required this.isExpanded,
    required this.onTap,
  });

  final _NavDestData data;
  final bool isSelected;
  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      customBorder: const RoundedRectangleBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: SizedBox(
          height: 40,
          child: Row(
            children: [
              // ── Icon pill ──────────────────────────────────────────────
              AnimatedContainer(
                duration: _kAnimDuration,
                width: 44,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorScheme.secondaryContainer
                      : colorScheme.secondaryContainer.withValues(alpha: 0.0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isSelected ? data.selectedIcon : data.icon,
                  size: 22,
                  color: isSelected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),

              // ── Label ─────────────────────────────────────────────────
              AnimatedOpacity(
                opacity: isExpanded ? 1.0 : 0.0,
                duration: _kAnimDuration,
                child: Text(
                  data.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
