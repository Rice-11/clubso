/// Tracks which page is selected in the admin dashboard.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DashboardDestination {
  overview('Overview', 'Dashboard Overview'),
  clubRegistry('Club Registry', 'Club Registry'),
  transferRequests('Transfer Requests', 'Leadership Transfer Requests'),
  eventQueue('Event Queue', 'Event Approvals'),
  activeEvents('Active Events', 'Active Events'),
  safetyCenter('Safety Center', 'Safety Center'),
  clubHealth('Club Health', 'Club Health Monitor'),
  auditLogs('Audit Logs', 'System Audit Logs'),
  analytics('Analytics', 'Analytics & Reports'),
  liveFeed('Live Feed', 'Live Campus Feed'),
  userManagement('User Management', 'Access Control'),
  provisionAdmin('Provision Admin', 'Admin Provisioning'),
  uiCatalogue('UI Kit', 'UI Component Catalogue');

  const DashboardDestination(this.label, this.title);

  final String label;

  final String title;
}

class DashboardNavigationState {
  const DashboardNavigationState({
    required this.currentDestination,
    required this.isEmergencyLockdownActive,
  });

  final DashboardDestination currentDestination;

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

class DashboardNavigationController extends Notifier<DashboardNavigationState> {
  @override
  DashboardNavigationState build() {
    return const DashboardNavigationState(
      currentDestination: DashboardDestination.overview,
      isEmergencyLockdownActive: false,
    );
  }

  void navigateTo(DashboardDestination destination) {
    state = state.copyWith(currentDestination: destination);
  }

  void toggleEmergencyLockdown() {
    state = state.copyWith(
      isEmergencyLockdownActive: !state.isEmergencyLockdownActive,
    );
  }

  void activateEmergencyLockdown() {
    state = state.copyWith(isEmergencyLockdownActive: true);
  }

  void deactivateEmergencyLockdown() {
    state = state.copyWith(isEmergencyLockdownActive: false);
  }

  int get currentIndex => state.currentDestination.index;
}

final dashboardNavigationProvider =
    NotifierProvider<DashboardNavigationController, DashboardNavigationState>(
      DashboardNavigationController.new,
    );
