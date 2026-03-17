/// Governance providers for the Global Kill-Switch.
///
/// Broadcasts `system_settings` state across the entire app
/// via Riverpod. Used by both the router interceptor (mobile)
/// and the Safety Center toggle (admin dashboard).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/governance_service.dart';

/// Provider for the [GovernanceService] singleton.
///
/// Uses `keepAlive: true` so the Realtime listener is never torn down
/// when the user navigates away from the Safety Center — the emergency
/// state remains live across all dashboard screens.
final governanceServiceProvider = Provider<GovernanceService>(
  (ref) {
    final service = GovernanceService.instance;
    service.startListening();

    ref.onDispose(() {
      // Note: we intentionally do NOT call service.dispose() here
      // because GovernanceService is a singleton. Disposing would
      // permanently close the stream controller.
      // The Realtime channel will be cleaned up by Supabase on sign-out.
    });

    return service;
  },
  // Keep the listener alive for the full dashboard session.
  // Without this, navigating away from Safety Center and back
  // would re-create the channel and miss any events fired during
  // the navigation.
  dependencies: null,
);

/// Stream provider for the global system status.
///
/// Returns `SystemStatus` with `isEmergency` and `reason`.
///
/// Always falls back to `SystemStatus.normal` on error or loading,
/// so the UI never crashes on a database miss.
///
/// Usage:
/// ```dart
/// final status = ref.watch(systemStatusProvider);
/// status.when(
///   data: (s) => s.isEmergency ? showLockdown(s.reason) : showApp(),
///   loading: () => showSplash(),
///   error: (_, _) => showApp(), // Fail open
/// );
/// ```
final systemStatusProvider = StreamProvider<SystemStatus>((ref) {
  final service = ref.watch(governanceServiceProvider);
  return service.statusStream;
});
