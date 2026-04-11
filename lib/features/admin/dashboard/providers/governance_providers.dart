/// Governance providers scoped to the admin's university.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/governance_service.dart';
import 'admin_session_provider.dart';

/// Initializes [GovernanceService] with the current admin's university scope.
final adminGovernanceServiceProvider = FutureProvider<GovernanceService>((
  ref,
) async {
  final session = await ref.watch(adminSessionProvider.future);
  final service = GovernanceService.instance;
  await service.startListening(
    universityId: session.universityId,
    profileId: session.profileId,
  );
  return service;
});

/// Stream provider for system status scoped to the current admin's university.
final adminSystemStatusProvider = StreamProvider<SystemStatus>((ref) async* {
  final service = await ref.watch(adminGovernanceServiceProvider.future);
  yield service.currentStatus;
  yield* service.statusStream;
});
