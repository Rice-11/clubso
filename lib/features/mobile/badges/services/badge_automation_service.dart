library;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../notification/models/notification_model.dart';
import '../../notification/repositories/notification_repository.dart';
import '../repositories/badge_repository.dart';

/// Application-level badge automation based on feature actions.
///
/// Per spec, badge checks run in app/backend service code after successful
/// actions (event attendance, membership updates, etc).
class BadgeAutomationService {
  BadgeAutomationService._();

  static final BadgeAutomationService instance = BadgeAutomationService._();

  static const Set<int> _stackMilestones = {5, 10, 25, 50, 100};
  static const Set<String> _leadershipRoles = {
    'committee',
    'secretary',
    'treasurer',
    'vice_president',
    'president',
  };

  SupabaseClient get _client => SupabaseService.client;

  Future<void> _awardAndNotifyByName({
    required String profileId,
    required String badgeName,
    bool incrementStackable = true,
  }) async {
    final award = await BadgeRepository.instance.awardBadgeByNameWithResult(
      profileId: profileId,
      badgeName: badgeName,
      incrementStackable: incrementStackable,
    );
    await _handleAwardNotification(award);
  }

  Future<void> _ensureAndNotifyByName({
    required String profileId,
    required String badgeName,
  }) async {
    final award = await BadgeRepository.instance.ensureBadgeByName(
      profileId: profileId,
      badgeName: badgeName,
    );
    await _handleAwardNotification(award);
  }

  Future<void> _notifyBadgeAward(BadgeAwardResult award) async {
    final title = award.isFirstEarn
        ? '🏆 New Badge Unlocked!'
        : '🎉 Badge Milestone!';
    final body = award.isFirstEarn
        ? 'You earned ${award.badgeName}.'
        : '${award.badgeName} ×${award.newCount}! Keep it up!';

    await NotificationRepository.instance.sendNotification(
      recipientProfileId: award.profileId,
      type: NotificationType.badgeEarned,
      title: title,
      body: body,
      referenceId: award.badgeId,
      referenceType: 'badge',
    );
  }

  Future<void> _handleAwardNotification(BadgeAwardResult? award) async {
    if (award == null) return;

    final shouldNotify =
        award.isFirstEarn || _stackMilestones.contains(award.newCount);
    if (!shouldNotify) return;

    try {
      await _notifyBadgeAward(award);
    } on AppException catch (e) {
      debugPrint('[BadgeAutomationService] Badge notification failed: $e');
    }
  }

  Future<void> _ensureRoleBadge({
    required String profileId,
    required String role,
  }) async {
    final badgeName = switch (role) {
      'president' => 'Club President',
      'vice_president' => 'Vice President',
      _ => 'Committee Member',
    };

    await _ensureAndNotifyByName(profileId: profileId, badgeName: badgeName);
  }

  /// Call after a student is marked attended (check-in or manual presence).
  Future<void> onAttendanceMarked({required String registrationId}) async {
    try {
      final reg = await _client
          .from(Tables.eventRegistrations)
          .select('''
            profile_id,
            event:event(id, club_id, event_type)
          ''')
          .eq('id', registrationId)
          .maybeSingle();
      if (reg == null) return;

      final profileId = reg['profile_id'] as String?;
      final event = reg['event'] as Map<String, dynamic>?;
      if (profileId == null || event == null) return;

      final eventId = event['id'] as String?;
      final eventType = event['event_type'] as String? ?? 'event';
      if (eventId == null) return;

      await _awardAndNotifyByName(
        profileId: profileId,
        badgeName: 'Event Participant',
      );

      if (eventType == 'volunteer') {
        await _awardAndNotifyByName(
          profileId: profileId,
          badgeName: 'Volunteer Hero',
        );
      }

      final attendedRows = await _client
          .from(Tables.eventRegistrations)
          .select('''
            event:event!inner(club_id)
          ''')
          .eq('profile_id', profileId)
          .eq('status', 'attended');

      final attendedCount = (attendedRows as List).length;
      if (attendedCount >= 5) {
        await _ensureAndNotifyByName(
          profileId: profileId,
          badgeName: 'Event Veteran',
        );
      }
      // User requested "8 events" milestone behaviour. Current DB copy says
      // Event Legend is 7+, so we honor the stricter threshold in-app.
      if (attendedCount >= 8) {
        await _ensureAndNotifyByName(
          profileId: profileId,
          badgeName: 'Event Legend',
        );
      }
      if (attendedCount >= 10) {
        await _ensureAndNotifyByName(
          profileId: profileId,
          badgeName: 'Event Icon',
        );
      }

      final uniqueClubs = <String>{};
      for (final row in attendedRows) {
        final eventRow = row['event'] as Map<String, dynamic>?;
        final clubId = eventRow?['club_id'] as String?;
        if (clubId != null && clubId.isNotEmpty) uniqueClubs.add(clubId);
      }
      if (uniqueClubs.length >= 5) {
        await _ensureAndNotifyByName(
          profileId: profileId,
          badgeName: 'Social Butterfly',
        );
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Call after membership insert/reactivation succeeds.
  Future<void> onMembershipActivated({required String profileId}) async {
    try {
      final memberships = await _client
          .from(Tables.clubMemberships)
          .select('club_id, role, status')
          .eq('profile_id', profileId)
          .eq('status', 'active');

      final activeMemberships = (memberships as List);
      final uniqueClubs = activeMemberships
          .map((m) => m['club_id'] as String?)
          .whereType<String>()
          .toSet();

      if (uniqueClubs.length >= 3) {
        await _ensureAndNotifyByName(
          profileId: profileId,
          badgeName: 'Club Enthusiast',
        );
      }

      final hasLeadership = activeMemberships.any(
        (m) => _leadershipRoles.contains(m['role'] as String? ?? ''),
      );
      if (hasLeadership) {
        await _ensureAndNotifyByName(
          profileId: profileId,
          badgeName: 'Committee Member',
        );
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Call after a member role update succeeds.
  Future<void> onMemberRoleUpdated({
    required String membershipId,
    required String newRole,
  }) async {
    if (!_leadershipRoles.contains(newRole)) return;

    try {
      final membership = await _client
          .from(Tables.clubMemberships)
          .select('profile_id, status')
          .eq('id', membershipId)
          .maybeSingle();
      if (membership == null) return;
      if ((membership['status'] as String?) != 'active') return;

      final profileId = membership['profile_id'] as String?;
      if (profileId == null) return;

      await _ensureAndNotifyByName(
        profileId: profileId,
        badgeName: 'Committee Member',
      );

      await _ensureRoleBadge(profileId: profileId, role: newRole);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Call after an event is marked completed.
  Future<void> onEventCompleted({required String eventId}) async {
    try {
      final event = await _client
          .from(Tables.event)
          .select('created_by_id')
          .eq('id', eventId)
          .maybeSingle();
      if (event == null) return;
      final creatorProfileId = event['created_by_id'] as String?;
      if (creatorProfileId == null || creatorProfileId.isEmpty) return;

      await _awardAndNotifyByName(
        profileId: creatorProfileId,
        badgeName: 'Event Organizer',
      );
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }
}
