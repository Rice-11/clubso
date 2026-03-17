/// Riverpod providers for the Audit Logs screen.
///
/// Provides paginated access to audit trail data for the admin dashboard.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/audit_log_model.dart';
import '../../../../core/services/audit_service.dart';

/// Provider for the [AuditService] singleton.
final auditServiceProvider = Provider<AuditService>((ref) {
  return AuditService.instance;
});

/// Fetches audit logs (newest first) for the Audit Logs screen.
///
/// Usage:
/// ```dart
/// final asyncLogs = ref.watch(auditLogsProvider);
/// asyncLogs.when(
///   data: (logs) => buildLogList(logs),
///   loading: () => showSpinner(),
///   error: (e, _) => showError(e),
/// );
/// ```
final auditLogsProvider = FutureProvider<List<AuditLogModel>>((ref) async {
  final service = ref.watch(auditServiceProvider);
  return service.fetchLogs();
});
