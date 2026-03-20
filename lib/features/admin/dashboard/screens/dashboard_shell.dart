/// Dashboard Shell for CLUBSO Admin Portal.
///
/// Main layout with sidebar navigation and page routing.
/// Uses Riverpod for state management.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/controllers/navigation_controller.dart';
import 'package:clubso/features/admin/dashboard/widgets/dashboard_header.dart';
import 'package:clubso/features/admin/dashboard/widgets/dashboard_sidebar.dart';
import 'dashboard_overview_screen.dart';
import 'club_registry_screen.dart';
import 'safety_center_screen.dart';
import 'club_health_screen.dart';
import 'audit_logs_screen.dart';
import 'moderator_test_screen.dart';
import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/features/admin/analytics/screens/analytics_screen.dart';
import 'package:clubso/features/admin/event_management/screens/event_approval_screen.dart';
import '../widgets/create_announcement_dialog.dart';
import 'live_campus_feed_screen.dart';

/// Main dashboard shell with sidebar navigation.
class DashboardShell extends ConsumerWidget {
  const DashboardShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(dashboardNavigationProvider);

    return Scaffold(
      body: Row(
        children: [
          // Sidebar Navigation
          const DashboardSidebar(),

          // Main Content Area
          Expanded(
            child: Column(
              children: [
                // Header with Kill-Switch
                const DashboardHeader(),

                // Page Content
                Expanded(
                  child: _buildPageContent(navigationState.currentDestination),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final success = await showDialog<bool>(
            context: context,
            builder: (_) => const CreateAnnouncementDialog(),
          );
          if (success == true && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.white),
                    SizedBox(width: 12),
                    Text('Announcement published successfully.'),
                  ],
                ),
                backgroundColor: AppColors.info,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }
        },
        icon: const Icon(Icons.campaign_rounded),
        label: const Text(
          'New Announcement',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.info,
        foregroundColor: AppColors.white,
        elevation: 4,
      ),
    );
  }

  /// Build page content based on current destination.
  Widget _buildPageContent(DashboardDestination destination) {
    switch (destination) {
      case DashboardDestination.overview:
        return const DashboardOverviewScreen();
      case DashboardDestination.clubRegistry:
        return const ClubRegistryScreen();
      case DashboardDestination.eventQueue:
        return const EventApprovalScreen();
      case DashboardDestination.safetyCenter:
        return const SafetyCenterScreen();
      case DashboardDestination.clubHealth:
        return const ClubHealthScreen();
      case DashboardDestination.auditLogs:
        return const AuditLogsScreen();
      case DashboardDestination.analytics:
        return const AnalyticsScreen();
      case DashboardDestination.moderatorTest:
        return const ModeratorTestScreen();
      case DashboardDestination.liveFeed:
        return const LiveCampusFeedScreen();
    }
  }
}
