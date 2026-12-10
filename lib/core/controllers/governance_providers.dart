/// Shares emergency lockdown status across the app.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/governance_service.dart';

/// Keeps listening for emergency lockdown updates for the whole session so moving between screens never misses alerts.
final governanceServiceProvider = Provider<GovernanceService>(
  (ref) {
    final service = GovernanceService.instance;
    service.startListening();

    ref.onDispose(() {
      // Keep the shared service open; closing it would stop updates for everyone.
    });

    return service;
  },
  dependencies: null,
);

/// Streams the current lockdown status (defaults to normal while loading or on error).
final systemStatusProvider = StreamProvider<SystemStatus>((ref) {
  final service = ref.watch(governanceServiceProvider);
  return service.statusStream;
});
