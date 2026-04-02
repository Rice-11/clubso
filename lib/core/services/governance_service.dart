/// Governance Service for CLUBSO — Global Kill-Switch.
///
/// Listens to `system_settings` via Supabase Realtime and exposes
/// emergency state as a stream. Provides methods for Super Admin
/// to activate/deactivate emergency mode.
///
/// FR 1.2: Safety and Security Module — System Temporal Shutdown.
library;

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import 'audit_service.dart';
import 'supabase_service.dart';

/// System status record from `system_settings`.
class SystemStatus {
  /// Whether the system is in emergency lockdown.
  final bool isEmergency;

  /// The reason for the emergency (empty if not in emergency).
  final String reason;

  /// The type of emergency (e.g. 'pandemic', 'security', 'fire').
  final String? emergencyType;

  /// Timestamp of the last status change.
  final DateTime? updatedAt;

  const SystemStatus({
    required this.isEmergency,
    required this.reason,
    this.emergencyType,
    this.updatedAt,
  });

  /// Default safe state.
  static const normal = SystemStatus(isEmergency: false, reason: '');

  factory SystemStatus.fromJson(Map<String, dynamic> json) {
    return SystemStatus(
      isEmergency: json['is_emergency'] as bool? ?? false,
      reason: json['reason'] as String? ?? '',
      emergencyType: json['emergency_type'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}

/// Governance service managing the Global Kill-Switch.
///
/// Usage:
/// ```dart
/// final service = GovernanceService.instance;
/// service.startListening();
///
/// // Listen for changes
/// service.statusStream.listen((status) {
///   if (status.isEmergency) showMaintenanceScreen(status.reason);
/// });
///
/// // Super Admin activates emergency
/// await service.activateEmergency('Security incident on campus');
/// ```
class GovernanceService {
  GovernanceService._();

  /// Singleton instance.
  static final GovernanceService instance = GovernanceService._();

  /// Stream controller for system status updates.
  final _statusController = StreamController<SystemStatus>.broadcast();

  /// Stream of system status changes.
  Stream<SystemStatus> get statusStream => _statusController.stream;

  /// Last known status (cached for synchronous access).
  SystemStatus _lastStatus = SystemStatus.normal;

  /// Current system status.
  SystemStatus get currentStatus => _lastStatus;

  /// The UUID of the settings row — fetched on first load and reused.
  /// This avoids the `.eq('id', 1)` integer bug.
  String? _rowId;

  /// Guard against double-subscription.
  bool _isListening = false;

  // ============================================================
  // Initialization & Realtime
  // ============================================================

  /// Start listening to `system_settings` via Supabase Realtime.
  ///
  /// Also fetches the initial state immediately.
  /// Safe to call multiple times — subsequent calls are no-ops.
  Future<void> startListening() async {
    if (_isListening) return;
    _isListening = true;

    // Fetch initial state (and cache the row UUID).
    await _fetchCurrentStatus();

    // Subscribe to Realtime changes
    SupabaseService.client
        .channel('governance_system_settings')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: Tables.systemSettings,
          callback: (payload) {
            final newRow = payload.newRecord;
            // Refresh cached row ID in case it changed.
            if (newRow['id'] != null) {
              _rowId = newRow['id'] as String;
            }
            final status = SystemStatus.fromJson(newRow);
            _lastStatus = status;
            _statusController.add(status);
          },
        )
        .subscribe();
  }

  /// Fetch current status from database.
  ///
  /// - If a row exists: caches the UUID, emits the status.
  /// - If no row exists: inserts a safe-default row, then emits normal.
  /// - If the fetch throws: emits normal (fail-open).
  Future<void> _fetchCurrentStatus() async {
    try {
      final response = await SupabaseService.from(
        Tables.systemSettings,
      ).select().limit(1).maybeSingle();

      if (response != null) {
        // ✅ Cache the real UUID so updates use it.
        _rowId = response['id'] as String?;
        _lastStatus = SystemStatus.fromJson(response);
      } else {
        // No row found — emit safe default immediately so the UI
        // never hangs in a loading state.
        _lastStatus = SystemStatus.normal;
      }

      _statusController.add(_lastStatus);
    } catch (_) {
      // Fail-open: default to normal if fetch fails.
      _statusController.add(SystemStatus.normal);
    }
  }

  // ============================================================
  // Emergency Controls (Super Admin Only)
  // ============================================================

  /// Activate emergency lockdown.
  ///
  /// Sets `is_emergency = true` with the given reason and optional type.
  /// The Realtime listener will automatically broadcast the change.
  Future<void> activateEmergency(
    String reason, {
    String? emergencyType,
  }) async {
    final id = _rowId;
    if (id == null) {
      throw Exception(
        'System settings not initialised — try again in a moment.',
      );
    }

    await SupabaseService.from(Tables.systemSettings)
        .update({
          'is_emergency': true,
          'reason': reason,
          'emergency_type': emergencyType,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id);

    AuditService.instance.logAction(
      action: 'SYSTEM_SHUTDOWN',
      entity: 'system',
      description: 'Emergency lockdown activated',
      metadata: {'reason': reason, 'emergency_type': emergencyType},
    );
  }

  /// Deactivate emergency lockdown.
  ///
  /// Sets `is_emergency = false` and clears the reason and type.
  Future<void> deactivateEmergency() async {
    final id = _rowId;
    if (id == null) {
      throw Exception(
        'System settings not initialised — try again in a moment.',
      );
    }

    await SupabaseService.from(Tables.systemSettings)
        .update({
          'is_emergency': false,
          'reason': '',
          'emergency_type': null,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id);

    AuditService.instance.logAction(
      action: 'SYSTEM_RESTORE',
      entity: 'system',
      description: 'Emergency lockdown deactivated',
    );
  }

  /// Dispose resources.
  void dispose() {
    _isListening = false;
    _statusController.close();
  }
}
