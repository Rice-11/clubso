/// Dashboard Navigation Controller for CLUBSO.
///
/// Tier 2 Logic - Manages dashboard navigation state with Riverpod.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Navigation destinations for the admin dashboard.
enum DashboardDestination {
  overview('Overview', 'Dashboard Overview'),
  clubRegistry('Club Registry', 'Club Registry'),
  eventQueue('Event Queue', 'Event Approvals'),
  safetyCenter('Safety Center', 'Safety Center'),
  clubHealth('Club Health', 'Club Health Monitor'),
  communications('Communications', 'Communications'),
  reporting('Reporting', 'Report Generation'),
  auditLogs('Audit Logs', 'System Audit Logs'),
  analytics('Analytics', 'Analytics & Reporting'),
  liveFeed('Live Feed', 'Live Campus Feed'),
  userManagement('User Management', 'Access Control'),
  provisionAdmin('Provision Admin', 'Admin Provisioning');

  const DashboardDestination(this.label, this.title);

  /// Short label for navigation rail.
  final String label;

  /// Full title for page header.
  final String title;
}

/// Navigation state model.
class DashboardNavigationState {
  const DashboardNavigationState({
    required this.currentDestination,
    required this.isEmergencyLockdownActive,
  });

  /// Current active destination.
  final DashboardDestination currentDestination;

  /// Whether emergency lockdown is active.
  final bool isEmergencyLockdownActive;

  DashboardNavigationState copyWith({
    DashboardDestination? currentDestination,
    bool? isEmergencyLockdownActive,
  }) {
    return DashboardNavigationState(
      currentDestination: currentDestination ?? this.currentDestination,
      isEmergencyLockdownActive:
          isEmergencyLockdownActive ?? this.isEmergencyLockdownActive,
    );
  }
}

/// Navigation Controller for the admin dashboard.
///
/// Manages dashboard navigation state without UI dependencies.
class DashboardNavigationController extends Notifier<DashboardNavigationState> {
  @override
  DashboardNavigationState build() {
    return const DashboardNavigationState(
      currentDestination: DashboardDestination.overview,
      isEmergencyLockdownActive: false,
    );
  }

  /// Navigate to a specific destination.
  void navigateTo(DashboardDestination destination) {
    state = state.copyWith(currentDestination: destination);
  }

  /// Toggle emergency lockdown state.
  void toggleEmergencyLockdown() {
    state = state.copyWith(
      isEmergencyLockdownActive: !state.isEmergencyLockdownActive,
    );
  }

  /// Activate emergency lockdown.
  void activateEmergencyLockdown() {
    state = state.copyWith(isEmergencyLockdownActive: true);
  }

  /// Deactivate emergency lockdown.
  void deactivateEmergencyLockdown() {
    state = state.copyWith(isEmergencyLockdownActive: false);
  }

  /// Get current page index (for NavigationRail).
  int get currentIndex => state.currentDestination.index;
}

/// Provider for dashboard navigation controller.
final dashboardNavigationProvider =
    NotifierProvider<DashboardNavigationController, DashboardNavigationState>(
      DashboardNavigationController.new,
    );
