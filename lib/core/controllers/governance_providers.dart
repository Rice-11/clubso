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
/// Starts the Realtime listener on first access.
final governanceServiceProvider = Provider<GovernanceService>((ref) {
  final service = GovernanceService.instance;
  service.startListening();

  ref.onDispose(() {
    service.dispose();
  });

  return service;
});

/// Stream provider for the global system status.
///
/// Returns `SystemStatus` with `isEmergency` and `reason`.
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
