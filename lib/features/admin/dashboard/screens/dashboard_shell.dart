/// Main dashboard layout with sidebar navigation and a 15-minute idle auto-logout.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/controllers/navigation_controller.dart';
import 'package:clubso/core/services/auth_service.dart';
import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/core/widgets/app_toast.dart';
import 'package:clubso/features/admin/dashboard/providers/admin_session_provider.dart';
import 'package:clubso/features/admin/dashboard/widgets/dashboard_header.dart';
import 'package:clubso/features/admin/dashboard/widgets/dashboard_sidebar.dart';
import 'package:clubso/features/shared/auth/providers/auth_providers.dart';
import 'dashboard_overview_screen.dart';
import 'club_registry_screen.dart';
import 'transfer_requests_screen.dart';
import 'safety_center_screen.dart';
import 'club_health_screen.dart';
import 'audit_logs_screen.dart';
import 'package:clubso/features/admin/analytics/screens/analytics_screen.dart';
import 'package:clubso/features/admin/event_management/screens/event_approval_screen.dart';
import 'package:clubso/features/admin/event_management/screens/active_events_screen.dart';
import '../widgets/create_announcement_dialog.dart';
import 'live_campus_feed_screen.dart';
import 'user_role_management_screen.dart';
import 'provision_admin_screen.dart';
import 'ui_catalogue_screen.dart';

class DashboardShell extends ConsumerStatefulWidget {
  const DashboardShell({super.key});

  @override
  ConsumerState<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends ConsumerState<DashboardShell> {
  static const _kIdleTimeout = Duration(minutes: 15);
  static const _kAdminContentMaxWidth = 1520.0;
  static const _kAdminPageMaxWidth = 1200.0;

  Timer? _inactivityTimer;

  @override
  void initState() {
    super.initState();
    _resetTimer();
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    super.dispose();
  }

  void _resetTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_kIdleTimeout, _handleTimeout);
  }

  /// Signs the admin out when idle and marks the session as expired for the login banner.
  Future<void> _handleTimeout() async {
    if (!mounted) return;

    // Set the expired flag before signing out so the login page shows the banner right away.
    ref.read(sessionExpiredProvider.notifier).set(true);

    // Sign out through AuthService so the router redirects to /admin/login.
    await AuthService().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final navigationState = ref.watch(dashboardNavigationProvider);
    final sessionAsync = ref.watch(adminSessionProvider);

    // Wait until the admin's university is loaded so child queries do not run unscoped.
    if (sessionAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (sessionAsync.hasError) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.danger,
              ),
              const SizedBox(height: 16),
              Text(
                'Unable to resolve university association.\n'
                '${sessionAsync.error}',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Listen for key presses, clicks, and scrolls, but ignore mouse movement so the timer does not reset every frame.
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) _resetTimer();
        return KeyEventResult.ignored;
      },
      child: Listener(
        onPointerDown: (_) => _resetTimer(),
        onPointerSignal: (_) => _resetTimer(),
        child: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: Row(
                  children: [
                    // Reserve only the collapsed sidebar width so expanding it floats over the page without shifting content.
                    const SizedBox(width: dashboardSidebarCollapsedWidth),

                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: _kAdminContentMaxWidth,
                          ),
                          child: Column(
                            children: [
                              const DashboardHeader(),

                              Expanded(
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: _kAdminPageMaxWidth,
                                    ),
                                    child: _buildPageContent(
                                      navigationState.currentDestination,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: DashboardSidebar(),
              ),
            ],
          ),
          // Only show this button on the overview page so it does not cover content on other screens.
          floatingActionButton:
              navigationState.currentDestination ==
                  DashboardDestination.overview
              ? FloatingActionButton.extended(
                  onPressed: () async {
                    final success = await showDialog<bool>(
                      context: context,
                      builder: (_) => const CreateAnnouncementDialog(),
                    );
                    if (success == true && context.mounted) {
                      AppToast.showSuccess(
                        context,
                        'Announcement published successfully.',
                      );
                    }
                  },
                  icon: const Icon(Icons.campaign_rounded),
                  label: const Text(
                    'New Announcement',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  elevation: 2,
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildPageContent(DashboardDestination destination) {
    switch (destination) {
      case DashboardDestination.overview:
        return const DashboardOverviewScreen();
      case DashboardDestination.clubRegistry:
        return const ClubRegistryScreen();
      case DashboardDestination.transferRequests:
        return const TransferRequestsScreen();
      case DashboardDestination.eventQueue:
        return const EventApprovalScreen();
      case DashboardDestination.activeEvents:
        return const ActiveEventsScreen();
      case DashboardDestination.safetyCenter:
        return const SafetyCenterScreen();
      case DashboardDestination.clubHealth:
        return const ClubHealthScreen();
      case DashboardDestination.auditLogs:
        return const AuditLogsScreen();
      case DashboardDestination.analytics:
        return const AnalyticsScreen();
      case DashboardDestination.liveFeed:
        return const LiveCampusFeedScreen();
      case DashboardDestination.userManagement:
        return const UserRoleManagementScreen();
      case DashboardDestination.provisionAdmin:
        return const ProvisionAdminScreen();
      case DashboardDestination.uiCatalogue:
        return kDebugMode ? const UiCatalogueScreen() : const SizedBox.shrink();
    }
  }
}
