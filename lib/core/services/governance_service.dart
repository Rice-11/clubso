/// Listens for emergency campus lockdowns in real time and lets Super Admins turn lockdown on or off.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_constants.dart';
import 'audit_service.dart';
import 'supabase_service.dart';

class SystemStatus {
  final bool isEmergency;

  final String reason;

  final String? emergencyType;

  final String? universityId;

  final DateTime? updatedAt;

  const SystemStatus({
    required this.isEmergency,
    required this.reason,
    this.emergencyType,
    this.universityId,
    this.updatedAt,
  });

  static const normal = SystemStatus(isEmergency: false, reason: '');

  factory SystemStatus.fromJson(Map<String, dynamic> json) {
    return SystemStatus(
      isEmergency: json['is_emergency'] as bool? ?? false,
      reason: json['reason'] as String? ?? '',
      emergencyType: json['emergency_type'] as String?,
      universityId: json['university_id'] as String?,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}

class GovernanceService {
  GovernanceService._();

  static final GovernanceService instance = GovernanceService._();

  static const String _universityColumn = 'uni_id';

  final _statusController = StreamController<SystemStatus>.broadcast();

  Stream<SystemStatus> get statusStream => _statusController.stream;

  /// Cached latest status so callers can read it right away.
  SystemStatus _lastStatus = SystemStatus.normal;

  SystemStatus get currentStatus => _lastStatus;

  /// Database ID of the active settings row.
  String? _rowId;

  /// Limits lockdown checks to one university when set (null means global).
  String? _activeUniversityId;

  /// Profile ID used when creating a new settings row for a university.
  String? _activeProfileId;

  RealtimeChannel? _settingsChannel;

  bool _isListening = false;

  static const int _maxNotificationContentLength = 255;
  static const List<String> _cancellableEventStatuses = <String>[
    'pending_approval',
    'approved',
    'published',
    'delayed',
  ];

  String _normalizeNotificationContent(String body) {
    if (body.length <= _maxNotificationContentLength) return body;
    return '${body.substring(0, _maxNotificationContentLength - 3)}...';
  }

  Future<void> _cancelTodaysEventsForUniversity({
    required String universityId,
    required String reason,
  }) async {
    final now = DateTime.now();
    final dayStartLocal = DateTime(now.year, now.month, now.day);
    final dayEndLocal = dayStartLocal.add(const Duration(days: 1));
    final dayStartUtc = dayStartLocal.toUtc();
    final dayEndUtc = dayEndLocal.toUtc();

    final rows = await SupabaseService.from(Tables.event)
        .select('id, title')
        .eq('university_id', universityId)
        .inFilter('status', _cancellableEventStatuses)
        .gte('start_time', dayStartUtc.toIso8601String())
        .lt('start_time', dayEndUtc.toIso8601String());

    final events = (rows as List)
        .map(
          (row) => (
            id: row['id'] as String?,
            title: row['title'] as String? ?? 'Event',
          ),
        )
        .where((row) => row.id != null)
        .map((row) => (id: row.id!, title: row.title))
        .toList(growable: false);

    if (events.isEmpty) return;

    for (final event in events) {
      await SupabaseService.from(Tables.notification).insert({
        'type': 'event_cancelled',
        'title': 'Event Cancelled',
        'content': _normalizeNotificationContent(
          '"${event.title}" has been cancelled due to a campus emergency lockdown.',
        ),
        'reference_id': event.id,
        'reference_type': 'event',
      });
    }

    final eventIds = events.map((e) => e.id).toList(growable: false);
    final cancelReason = reason.trim().isEmpty
        ? 'Cancelled due to campus emergency lockdown.'
        : 'Cancelled due to campus emergency lockdown: ${reason.trim()}';

    await SupabaseService.from(Tables.event)
        .update({'status': 'cancelled', 'cancel_reason': cancelReason})
        .inFilter('id', eventIds);

    await SupabaseService.from(Tables.eventRegistrations)
        .update({'status': 'cancelled'})
        .inFilter('event_id', eventIds)
        .inFilter('status', ['registered', 'waitlisted']);
  }

  Future<void> _broadcastEmergencyAlertToStudents({
    required String universityId,
    required String reason,
    String? emergencyType,
  }) async {
    final typeLabel = emergencyType?.trim();
    final message = _normalizeNotificationContent(
      '${typeLabel != null && typeLabel.isNotEmpty ? '$typeLabel emergency. ' : ''}'
      'Campus lockdown is active. Move to your nearest safe gathering zone immediately. '
      '${reason.trim()}',
    );

    final notification = await SupabaseService.from(Tables.notification)
        .insert({
          'type': 'emergency_alert',
          'title': 'Emergency Lockdown Activated',
          'content': message,
        })
        .select('id')
        .single();

    final notificationId = notification['id'] as String?;
    if (notificationId == null || notificationId.isEmpty) return;

    final students = await SupabaseService.from(
      Tables.student,
    ).select('profile_id').eq('university_id', universityId);

    final profileIds = (students as List)
        .map((row) => row['profile_id'] as String?)
        .whereType<String>()
        .toSet()
        .toList(growable: false);

    if (profileIds.isEmpty) return;

    const chunkSize = 500;
    for (var i = 0; i < profileIds.length; i += chunkSize) {
      final end = math.min(i + chunkSize, profileIds.length);
      final chunk = profileIds.sublist(i, end);

      await SupabaseService.from(Tables.notificationRecipient).insert(
        chunk
            .map(
              (profileId) => {
                'notification_id': notificationId,
                'profile_id': profileId,
                'is_read': false,
              },
            )
            .toList(growable: false),
      );
    }
  }

  /// Starts listening for lockdown updates for [universityId] (or globally if omitted).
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

    await _fetchCurrentStatus();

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
            // In global mode, ignore updates from other rows after locking onto the first one.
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

  /// Loads the current lockdown status, defaulting to normal if anything fails.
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
      // Default to normal so a database error does not lock everyone out.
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
      // Another client created the row first, so load that one instead.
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

  /// Turns on emergency lockdown, cancels today's campus events, and alerts students.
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

    final resolvedUniversityId = _activeUniversityId;
    if (resolvedUniversityId != null && resolvedUniversityId.isNotEmpty) {
      await _cancelTodaysEventsForUniversity(
        universityId: resolvedUniversityId,
        reason: reason,
      );
      await _broadcastEmergencyAlertToStudents(
        universityId: resolvedUniversityId,
        reason: reason,
        emergencyType: emergencyType,
      );
    }

    _lastStatus = SystemStatus(
      isEmergency: true,
      reason: reason,
      emergencyType: emergencyType,
      universityId: _activeUniversityId,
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

  /// Turns off emergency lockdown and clears the emergency message.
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
      universityId: _activeUniversityId,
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

  void dispose() {
    _isListening = false;
    _settingsChannel?.unsubscribe();
    _settingsChannel = null;
    _statusController.close();
  }
}
