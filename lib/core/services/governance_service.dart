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

  static const String _universityColumn = 'uni_id';

  /// Stream controller for system status updates.
  final _statusController = StreamController<SystemStatus>.broadcast();

  /// Stream of system status changes.
  Stream<SystemStatus> get statusStream => _statusController.stream;

  /// Last known status (cached for synchronous access).
  SystemStatus _lastStatus = SystemStatus.normal;

  /// Current system status.
  SystemStatus get currentStatus => _lastStatus;

  /// UUID of the active system_settings row.
  String? _rowId;

  /// Active university scope (null = legacy global mode).
  String? _activeUniversityId;

  /// Profile to attribute newly created scoped rows to.
  String? _activeProfileId;

  RealtimeChannel? _settingsChannel;

  /// Guard against duplicate subscriptions.
  bool _isListening = false;

  // ============================================================
  // Initialization & Realtime
  // ============================================================

  /// Start listening to `system_settings` via Supabase Realtime.
  ///
  /// Also fetches the initial state immediately.
  /// Safe to call multiple times.
  ///
  /// If [universityId] is supplied, the service is scoped to that campus
  /// (`system_settings.uni_id = universityId`) and will only read/update that
  /// row. If not supplied, it falls back to legacy global mode.
  Future<void> startListening({String? universityId, String? profileId}) async {
    final targetUniversityId = universityId ?? _activeUniversityId;
    final targetProfileId = profileId ?? _activeProfileId;
    final scopeChanged = _activeUniversityId != targetUniversityId;

    _activeUniversityId = targetUniversityId;
    _activeProfileId = targetProfileId;

    if (_isListening &&
        !scopeChanged &&
        _rowId != null &&
        _settingsChannel != null) {
      return;
    }

    _settingsChannel?.unsubscribe();
    _settingsChannel = null;

    _isListening = true;
    _rowId = null;

    // Fetch initial state (and cache scoped row UUID).
    await _fetchCurrentStatus();

    // Subscribe to Realtime changes (scoped when university is known).
    final channelName = targetUniversityId == null
        ? 'governance_system_settings'
        : 'governance_system_settings_$targetUniversityId';

    _settingsChannel = SupabaseService.client
        .channel(channelName)
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: Tables.systemSettings,
          filter: targetUniversityId == null
              ? null
              : PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: _universityColumn,
                  value: targetUniversityId,
                ),
          callback: (payload) {
            final newRow = payload.newRecord;
            if (newRow.isEmpty) return;

            final changedRowId = newRow['id']?.toString();
            // In legacy mode (unscoped), lock onto the first fetched row ID.
            if (_rowId != null && changedRowId != _rowId) {
              return;
            }
            if (changedRowId != null) {
              _rowId = changedRowId;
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
  /// - If scoped and no row exists: inserts a safe-default row for that scope.
  /// - If unscoped and no row exists: emits normal.
  /// - If the fetch throws: emits normal (fail-open).
  Future<void> _fetchCurrentStatus() async {
    try {
      final response = await (_activeUniversityId == null
          ? SupabaseService.from(Tables.systemSettings)
                .select()
                .order('updated_at', ascending: false)
                .limit(1)
                .maybeSingle()
          : SupabaseService.from(Tables.systemSettings)
                .select()
                .eq(_universityColumn, _activeUniversityId!)
                .order('updated_at', ascending: false)
                .limit(1)
                .maybeSingle());

      if (response != null) {
        _rowId = response['id']?.toString();
        _lastStatus = SystemStatus.fromJson(response);
      } else if (_activeUniversityId != null && _activeProfileId != null) {
        final inserted = await _insertScopedDefaultRow(
          universityId: _activeUniversityId!,
          profileId: _activeProfileId!,
        );
        _rowId = inserted['id']?.toString();
        _lastStatus = SystemStatus.fromJson(inserted);
      } else {
        _lastStatus = SystemStatus.normal;
      }

      _statusController.add(_lastStatus);
    } catch (_) {
      // Fail-open: default to normal if fetch fails.
      _lastStatus = SystemStatus.normal;
      _statusController.add(SystemStatus.normal);
    }
  }

  Future<Map<String, dynamic>> _insertScopedDefaultRow({
    required String universityId,
    required String profileId,
  }) async {
    try {
      final inserted = await SupabaseService.from(Tables.systemSettings)
          .insert({
            'profile_id': profileId,
            _universityColumn: universityId,
            'is_emergency': false,
            'reason': '',
            'emergency_type': null,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();
      return inserted;
    } on PostgrestException {
      // If another client inserted concurrently, load the existing row.
      final existing = await SupabaseService.from(Tables.systemSettings)
          .select()
          .eq(_universityColumn, universityId)
          .order('updated_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (existing == null) {
        rethrow;
      }
      return existing;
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
    String? universityId,
    String? profileId,
  }) async {
    await startListening(universityId: universityId, profileId: profileId);

    final id = _rowId;
    if (id == null) {
      throw Exception(
        'System settings not initialised — try again in a moment.',
      );
    }

    final nowIso = DateTime.now().toIso8601String();
    await SupabaseService.from(Tables.systemSettings)
        .update({
          'is_emergency': true,
          'reason': reason,
          'emergency_type': emergencyType,
          'updated_at': nowIso,
        })
        .eq('id', id);

    _lastStatus = SystemStatus(
      isEmergency: true,
      reason: reason,
      emergencyType: emergencyType,
      updatedAt: DateTime.tryParse(nowIso),
    );
    _statusController.add(_lastStatus);

    AuditService.instance.logAction(
      action: 'SYSTEM_SHUTDOWN',
      entity: 'system',
      description: 'Emergency lockdown activated',
      metadata: {
        'reason': reason,
        'emergency_type': emergencyType,
        _universityColumn: _activeUniversityId,
      },
    );
  }

  /// Deactivate emergency lockdown.
  ///
  /// Sets `is_emergency = false` and clears the reason and type.
  Future<void> deactivateEmergency({
    String? universityId,
    String? profileId,
  }) async {
    await startListening(universityId: universityId, profileId: profileId);

    final id = _rowId;
    if (id == null) {
      throw Exception(
        'System settings not initialised — try again in a moment.',
      );
    }

    final nowIso = DateTime.now().toIso8601String();
    await SupabaseService.from(Tables.systemSettings)
        .update({
          'is_emergency': false,
          'reason': '',
          'emergency_type': null,
          'updated_at': nowIso,
        })
        .eq('id', id);

    _lastStatus = SystemStatus(
      isEmergency: false,
      reason: '',
      emergencyType: null,
      updatedAt: DateTime.tryParse(nowIso),
    );
    _statusController.add(_lastStatus);

    AuditService.instance.logAction(
      action: 'SYSTEM_RESTORE',
      entity: 'system',
      description: 'Emergency lockdown deactivated',
      metadata: {_universityColumn: _activeUniversityId},
    );
  }

  /// Dispose resources.
  void dispose() {
    _isListening = false;
    _settingsChannel?.unsubscribe();
    _settingsChannel = null;
    _statusController.close();
  }
}
