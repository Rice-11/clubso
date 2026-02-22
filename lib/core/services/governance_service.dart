/// Governance Service for CLUBSO — Global Kill-Switch.
///
/// Listens to the `system_settings` table via Supabase Realtime
/// and exposes emergency state as a stream. Provides methods
/// for Super Admin to activate/deactivate emergency mode.
///
/// FR 1.2: Safety and Security Module — System Temporal Shutdown.
library;

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import 'supabase_service.dart';

/// System status record from `system_settings`.
class SystemStatus {
  /// Whether the system is in emergency lockdown.
  final bool isEmergency;

  /// The reason for the emergency (empty if not in emergency).
  final String reason;

  /// Timestamp of the last status change.
  final DateTime? updatedAt;

  const SystemStatus({
    required this.isEmergency,
    required this.reason,
    this.updatedAt,
  });

  /// Default safe state.
  static const normal = SystemStatus(isEmergency: false, reason: '');

  factory SystemStatus.fromJson(Map<String, dynamic> json) {
    return SystemStatus(
      isEmergency: json['is_emergency'] as bool? ?? false,
      reason: json['reason'] as String? ?? '',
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

  // ============================================================
  // Initialization & Realtime
  // ============================================================

  /// Start listening to `system_settings` via Supabase Realtime.
  ///
  /// Also fetches the initial state immediately.
  Future<void> startListening() async {
    // Fetch initial state
    await _fetchCurrentStatus();

    // Subscribe to Realtime changes
    SupabaseService.client
        .channel('governance_system_settings')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: Tables.systemSettings,
          callback: (payload) {
            final status = SystemStatus.fromJson(payload.newRecord);
            _lastStatus = status;
            _statusController.add(status);
          },
        )
        .subscribe();
  }

  /// Fetch current status from database.
  Future<void> _fetchCurrentStatus() async {
    try {
      final response = await SupabaseService.from(
        Tables.systemSettings,
      ).select().limit(1).maybeSingle();

      if (response != null) {
        _lastStatus = SystemStatus.fromJson(response);
        _statusController.add(_lastStatus);
      }
    } catch (_) {
      // Default to normal if fetch fails — fail open
      _statusController.add(SystemStatus.normal);
    }
  }

  // ============================================================
  // Emergency Controls (Super Admin Only)
  // ============================================================

  /// Activate emergency lockdown.
  ///
  /// Sets `is_emergency = true` with the given reason.
  /// The Realtime listener will automatically broadcast the change.
  Future<void> activateEmergency(String reason) async {
    await SupabaseService.from(Tables.systemSettings)
        .update({
          'is_emergency': true,
          'reason': reason,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', 1);
  }

  /// Deactivate emergency lockdown.
  ///
  /// Sets `is_emergency = false` and clears the reason.
  Future<void> deactivateEmergency() async {
    await SupabaseService.from(Tables.systemSettings)
        .update({
          'is_emergency': false,
          'reason': '',
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', 1);
  }

  /// Dispose resources.
  void dispose() {
    _statusController.close();
  }
}
