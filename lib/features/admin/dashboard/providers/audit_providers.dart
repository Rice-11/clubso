import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/audit_log_model.dart';
import '../../../../core/services/audit_service.dart';

final auditServiceProvider = Provider<AuditService>((ref) {
  return AuditService.instance;
});

final auditLogsProvider = FutureProvider<List<AuditLogModel>>((ref) async {
  final service = ref.watch(auditServiceProvider);
  return service.fetchLogs();
});
