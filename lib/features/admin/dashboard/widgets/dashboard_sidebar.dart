/// Dashboard Sidebar Navigation Component.
///
/// Material 3 NavigationRail with responsive design.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/controllers/navigation_controller.dart';

/// Sidebar navigation for the admin dashboard.
class DashboardSidebar extends ConsumerWidget {
  const DashboardSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(dashboardNavigationProvider);
    final navigationController = ref.read(dashboardNavigationProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return NavigationRail(
      selectedIndex: navigationState.currentDestination.index,
      onDestinationSelected: (index) {
        navigationController.navigateTo(DashboardDestination.values[index]);
      },
      backgroundColor: colorScheme.surfaceContainer,
      labelType: NavigationRailLabelType.all,
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Icon(
          Icons.admin_panel_settings,
          size: 40,
          color: colorScheme.primary,
        ),
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: Text('Dashboard'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.groups_outlined),
          selectedIcon: Icon(Icons.groups),
          label: Text('Club Registry'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.event_outlined),
          selectedIcon: Icon(Icons.event),
          label: Text('Event Queue'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.shield_outlined),
          selectedIcon: Icon(Icons.shield),
          label: Text('Safety Center'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.favorite_outlined),
          selectedIcon: Icon(Icons.favorite),
          label: Text('Club Health'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history),
          label: Text('Audit Logs'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.analytics_outlined),
          selectedIcon: Icon(Icons.analytics),
          label: Text('Analytics'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.feed_outlined),
          selectedIcon: Icon(Icons.feed),
          label: Text('Live Feed'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.manage_accounts_outlined),
          selectedIcon: Icon(Icons.manage_accounts),
          label: Text('Users'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.person_add_outlined),
          selectedIcon: Icon(Icons.person_add),
          label: Text('Provision'),
        ),
      ],
    );
  }
}
