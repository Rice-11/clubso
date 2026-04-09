/// Service for reviewing and resolving leadership transfer requests.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/leadership_transfer_request_model.dart';

class LeadershipTransferRequestService {
  LeadershipTransferRequestService._();

  static final LeadershipTransferRequestService instance =
      LeadershipTransferRequestService._();

  Future<List<LeadershipTransferRequestModel>> fetchPendingRequests({
    required String universityId,
  }) async {
    try {
      // Step 1: fetch pending requests with the club join (club has the FK).
      final response =
          await SupabaseService.from(Tables.leadershipTransferRequest)
              .select('*, club:club_id(name, university_id)')
              .eq('status', 'pending');

      final rows = (response as List).cast<Map<String, dynamic>>();

      // Filter to this university's clubs.
      final filtered =
          rows.where((r) {
            final club = r['club'] as Map<String, dynamic>?;
            return club?['university_id'] == universityId;
          }).toList();

      if (filtered.isEmpty) return [];

      // Step 2: collect all profile IDs needed (from + to).
      final profileIds = <String>{};
      for (final r in filtered) {
        final from = r['requested_by_id'] as String?;
        final to = r['transfer_to_id'] as String?;
        if (from != null && from.isNotEmpty) profileIds.add(from);
        if (to != null && to.isNotEmpty) profileIds.add(to);
      }

      // Step 3: batch-fetch profiles in one query.
      final profilesResponse = await SupabaseService.from(Tables.profile)
          .select('id, full_name, email')
          .inFilter('id', profileIds.toList());

      final profiles = <String, Map<String, dynamic>>{};
      for (final p
          in (profilesResponse as List).cast<Map<String, dynamic>>()) {
        final id = p['id'] as String?;
        if (id != null) profiles[id] = p;
      }

      // Step 4: merge profile data and build models.
      final requests =
          filtered.map((r) {
            final fromId = r['requested_by_id'] as String? ?? '';
            final toId = r['transfer_to_id'] as String? ?? '';
            return LeadershipTransferRequestModel.fromJson({
              ...r,
              'from_profile': profiles[fromId],
              'to_profile': profiles[toId],
            });
          }).toList()
            ..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));

      return requests;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> approveRequest({
    required LeadershipTransferRequestModel request,
    required String adminProfileId,
  }) async {
    if (request.fromProfileId == request.toProfileId) {
      throw const BusinessRuleException(
        'Incoming president must be different from the current president.',
      );
    }

    await _ensurePendingRequest(request.id);
    await _ensureActiveMembership(
      clubId: request.clubId,
      profileId: request.fromProfileId,
      missingMessage:
          'Current president is no longer an active member of this club.',
    );
    await _ensureActiveMembership(
      clubId: request.clubId,
      profileId: request.toProfileId,
      missingMessage: 'Selected successor is no longer an active club member.',
    );

    final nowIso = DateTime.now().toUtc().toIso8601String();

    try {
      await SupabaseService.from(Tables.clubMemberships)
          .update({'role': 'member', 'status': 'active', 'updated_at': nowIso})
          .eq('club_id', request.clubId)
          .eq('profile_id', request.fromProfileId)
          .eq('status', 'active');

      await SupabaseService.from(Tables.clubMemberships)
          .update({
            'role': 'president',
            'status': 'active',
            'updated_at': nowIso,
          })
          .eq('club_id', request.clubId)
          .eq('profile_id', request.toProfileId)
          .eq('status', 'active');

      await SupabaseService.from(Tables.clubMemberships)
          .update({'status': 'inactive', 'updated_at': nowIso})
          .eq('profile_id', request.toProfileId)
          .eq('status', 'active')
          .neq('club_id', request.clubId);

      final updatedRequest =
          await SupabaseService.from(Tables.leadershipTransferRequest)
              .update({'status': 'approved'})
              .eq('id', request.id)
              .eq('status', 'pending')
              .select('id');

      if ((updatedRequest as List).isEmpty) {
        throw const BusinessRuleException(
          'This transfer request has already been processed.',
        );
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    AuditService.instance.logAction(
      action: 'LEADERSHIP_TRANSFER_APPROVED',
      entity: 'leadership_transfer',
      description:
          'Approved leadership transfer for "${request.clubName}" from '
          '${request.fromProfileName} to ${request.toProfileName}.',
      metadata: {
        'transfer_request_id': request.id,
        'club_id': request.clubId,
        'from_profile_id': request.fromProfileId,
        'to_profile_id': request.toProfileId,
        'admin_profile_id': adminProfileId,
        'status': 'approved',
      },
    );
  }

  Future<void> rejectRequest({
    required LeadershipTransferRequestModel request,
    required String adminProfileId,
  }) async {
    await _ensurePendingRequest(request.id);

    try {
      final updatedRequest =
          await SupabaseService.from(Tables.leadershipTransferRequest)
              .update({'status': 'rejected'})
              .eq('id', request.id)
              .eq('status', 'pending')
              .select('id');

      if ((updatedRequest as List).isEmpty) {
        throw const BusinessRuleException(
          'This transfer request has already been processed.',
        );
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    AuditService.instance.logAction(
      action: 'LEADERSHIP_TRANSFER_REJECTED',
      entity: 'leadership_transfer',
      description:
          'Rejected leadership transfer for "${request.clubName}" from '
          '${request.fromProfileName} to ${request.toProfileName}.',
      metadata: {
        'transfer_request_id': request.id,
        'club_id': request.clubId,
        'from_profile_id': request.fromProfileId,
        'to_profile_id': request.toProfileId,
        'admin_profile_id': adminProfileId,
        'status': 'rejected',
      },
    );
  }

  Future<void> _ensurePendingRequest(String requestId) async {
    try {
      final row = await SupabaseService.from(
        Tables.leadershipTransferRequest,
      ).select('id, status').eq('id', requestId).maybeSingle();

      if (row == null) {
        throw NotFoundException.resource(
          'Leadership transfer request',
          requestId,
        );
      }

      if ((row['status'] as String?) != 'pending') {
        throw const BusinessRuleException(
          'This transfer request has already been processed.',
        );
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> _ensureActiveMembership({
    required String clubId,
    required String profileId,
    required String missingMessage,
  }) async {
    try {
      final row = await SupabaseService.from(Tables.clubMemberships)
          .select('id')
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .eq('status', 'active')
          .maybeSingle();

      if (row == null) {
        throw BusinessRuleException(missingMessage);
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }
}
