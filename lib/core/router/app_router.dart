/// GoRouter configuration for CLUBSO.
///
/// Defines the app's navigation structure for both mobile and admin.
library;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'route_names.dart';
import 'package:clubso/core/services/governance_service.dart';
import 'package:clubso/features/admin/dashboard/screens/dashboard_shell.dart';
import 'package:clubso/features/shared/auth/screens/maintenance_screen.dart';

/// The main router provider.
///
/// Usage in app.dart:
/// ```dart
/// final router = ref.watch(routerProvider);
/// return MaterialApp.router(routerConfig: router);
/// ```
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RoutePaths.home,
    debugLogDiagnostics: true, // Set to false in production
    // ============================================================
    // Platform-Based Route Enforcement
    // ============================================================
    // Web = Admin only (students use mobile app)
    // Mobile = Students only (admins use web)
    //
    // kIsWeb cannot be faked by users - it's determined at compile time.
    // This prevents web users from accessing /login by editing the URL.
    redirect: (context, state) {
      final path = state.matchedLocation;
      final isAdminRoute = path.startsWith('/admin');
      final isMaintenancePath = path == RoutePaths.maintenance;

      // ── Emergency Kill-Switch Redirect ──────────────
      // Admin routes are IMMUNE — Super Admin must remain functional.
      // Students are forced to /maintenance when is_emergency is true.
      final systemStatus = GovernanceService.instance.currentStatus;
      if (systemStatus.isEmergency && !isAdminRoute && !isMaintenancePath) {
        return RoutePaths.maintenance;
      }
      // If emergency is over and user is on /maintenance, send them home
      if (!systemStatus.isEmergency && isMaintenancePath) {
        return RoutePaths.home;
      }

      // WEB: Force all routes to /admin/*
      if (kIsWeb && !isAdminRoute && !isMaintenancePath) {
        return RoutePaths.adminDashboard;
      }

      // MOBILE: Block /admin/* routes
      if (!kIsWeb && isAdminRoute) {
        return RoutePaths.home;
      }

      // TODO: Add auth check here later
      // final isLoggedIn = ref.read(isAuthenticatedProvider);
      // if (!isLoggedIn) return kIsWeb ? '/admin/login' : '/login';

      return null;
    },

    // Error page
    errorBuilder: (context, state) => _ErrorScreen(error: state.error),

    routes: [
      // ============================================================
      // System Route
      // ============================================================
      GoRoute(
        path: RoutePaths.maintenance,
        name: RouteNames.maintenance,
        builder: (context, state) {
          final reason = GovernanceService.instance.currentStatus.reason;
          return MaintenanceScreen(reason: reason);
        },
      ),

      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const _PlaceholderScreen(title: 'Login'),
      ),
      GoRoute(
        path: RoutePaths.register,
        name: RouteNames.register,
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Register'),
      ),
      GoRoute(
        path: RoutePaths.verifyOtp,
        name: RouteNames.verifyOtp,
        builder: (context, state) =>
            const _PlaceholderScreen(title: 'Verify OTP'),
      ),

      // ============================================================
      // Mobile App Routes (with Bottom Navigation Shell)
      // ============================================================
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MobileShell(navigationShell: navigationShell);
        },
        branches: [
          // Feed Tab
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.feed,
                builder: (context, state) =>
                    const _PlaceholderScreen(title: 'Feed'),
              ),
            ],
          ),
          // Discover Tab
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.discover,
                name: RouteNames.discover,
                builder: (context, state) =>
                    const _PlaceholderScreen(title: 'Discover'),
              ),
            ],
          ),
          // Profile Tab
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                name: RouteNames.profile,
                builder: (context, state) =>
                    const _PlaceholderScreen(title: 'Profile'),
                routes: [
                  GoRoute(
                    path: 'edit',
                    name: RouteNames.editProfile,
                    builder: (context, state) =>
                        const _PlaceholderScreen(title: 'Edit Profile'),
                  ),
                  GoRoute(
                    path: 'settings',
                    name: RouteNames.settings,
                    builder: (context, state) =>
                        const _PlaceholderScreen(title: 'Settings'),
                  ),
                  GoRoute(
                    path: 'badges',
                    name: RouteNames.myBadges,
                    builder: (context, state) =>
                        const _PlaceholderScreen(title: 'My Badges'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // ============================================================
      // Detail Routes (outside shell)
      // ============================================================
      GoRoute(
        path: RoutePaths.clubDetail,
        name: RouteNames.clubDetail,
        builder: (context, state) {
          final clubId = state.pathParameters['id']!;
          return _PlaceholderScreen(title: 'Club: $clubId');
        },
      ),
      GoRoute(
        path: RoutePaths.eventDetail,
        name: RouteNames.eventDetail,
        builder: (context, state) {
          final eventId = state.pathParameters['id']!;
          return _PlaceholderScreen(title: 'Event: $eventId');
        },
      ),

      // ============================================================
      // Admin Routes
      // ============================================================
      GoRoute(
        path: RoutePaths.adminDashboard,
        name: RouteNames.adminDashboard,
        builder: (context, state) => const DashboardShell(),
        routes: [
          GoRoute(
            path: 'clubs',
            name: RouteNames.adminClubs,
            builder: (context, state) =>
                const _PlaceholderScreen(title: 'Admin: Clubs'),
          ),
          GoRoute(
            path: 'events',
            name: RouteNames.adminEvents,
            builder: (context, state) =>
                const _PlaceholderScreen(title: 'Admin: Events'),
          ),
          GoRoute(
            path: 'users',
            name: RouteNames.adminUsers,
            builder: (context, state) =>
                const _PlaceholderScreen(title: 'Admin: Users'),
          ),
        ],
      ),
    ],
  );
});

// ============================================================
// Placeholder Widgets (Replace with actual screens)
// ============================================================

/// Mobile app shell with bottom navigation.
class _MobileShell extends StatelessWidget {
  const _MobileShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

/// Placeholder screen for routes not yet implemented.
class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.construction,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Screen not yet implemented',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Error screen for navigation errors.
class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({this.error});

  final Exception? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Error')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Page not found', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            if (error != null)
              Text(
                error.toString(),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go(RoutePaths.home),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    );
  }
}
