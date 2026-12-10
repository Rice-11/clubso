import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../edge/health_score/health_score_result.dart';
import '../../badges/services/services.dart';
import '../models/club_appeal_model.dart';
import '../models/club_application_model.dart';
import '../models/club_membership_model.dart';
import '../models/club_model.dart';

class ClubRepository {
  ClubRepository._();
  static final ClubRepository instance = ClubRepository._();

  SupabaseClient get _client => SupabaseService.client;

  Future<List<ClubModel>> getClubs({
    required String universityId,
    String? category,
    String? searchQuery,
  }) async {
    try {
      var query = _client
          .from(Tables.club)
          .select()
          .eq('university_id', universityId)
          .eq('status', 'active');

      if (category != null) {
        query = query.eq('category', category);
      }

      final data = await query.order('name');

      var clubs = (data as List).map((e) => ClubModel.fromJson(e)).toList();

      if (searchQuery != null && searchQuery.isNotEmpty) {
        final q = searchQuery.toLowerCase();
        clubs = clubs
            .where(
              (c) =>
                  c.name.toLowerCase().contains(q) ||
                  c.description.toLowerCase().contains(q),
            )
            .toList();
      }

      return clubs;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<ClubModel> getClub(String clubId) async {
    try {
      final data = await _client
          .from(Tables.club)
          .select()
          .eq('id', clubId)
          .single();

      return ClubModel.fromJson(data);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') throw NotFoundException.club(clubId);
      throw NetworkException.serverError(e.message);
    }
  }

  /// Fetches live official and current-semester health scores instead of the stored snapshot.
  Future<HealthScoreResult> getLiveClubHealth(String clubId) async {
    try {
      final raw = await _client.rpc('calculate_all_club_health');

      if (raw is! List) {
        throw NetworkException.serverError(
          'Unexpected response from calculate_all_club_health RPC',
        );
      }

      Map<String, dynamic>? clubRow;
      for (final row in raw) {
        if (row is! Map) continue;
        final rowMap = Map<String, dynamic>.from(row);
        if (rowMap['club_id'] == clubId) {
          clubRow = rowMap;
          break;
        }
      }

      if (clubRow == null) {
        throw NotFoundException.resource('Club health score', clubId);
      }

      return HealthScoreResult.fromRpc(clubRow);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<ClubMembershipModel>> getMyMemberships(String profileId) async {
    try {
      final data = await _client
          .from(Tables.clubMemberships)
          .select('''
            *,
            club:club(id, name, logo_url, category, status)
            ''')
          .eq('profile_id', profileId)
          .eq('status', 'active')
          .order('joined_at', ascending: false);

      return (data as List)
          .map((e) => ClubMembershipModel.fromJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<ClubMembershipModel?> getMembership({
    required String clubId,
    required String profileId,
  }) async {
    try {
      final data = await _client
          .from(Tables.clubMemberships)
          .select()
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .eq('status', 'active')
          .maybeSingle();

      if (data == null) return null;
      return ClubMembershipModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<ClubMembershipModel>> getMembers(String clubId) async {
    try {
      final data = await _client
          .from(Tables.clubMemberships)
          .select('''
            *,
            profile:profile!profile_id(id, full_name, avatar_url, email)
            ''')
          .eq('club_id', clubId)
          .eq('status', 'active')
          .order('role')
          .order('joined_at');

      return (data as List)
          .map((e) => ClubMembershipModel.fromJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> updateMemberRole({
    required String membershipId,
    required MembershipRole newRole,
  }) async {
    try {
      await _client
          .from(Tables.clubMemberships)
          .update({'role': newRole.value})
          .eq('id', membershipId);
      try {
        await BadgeAutomationService.instance.onMemberRoleUpdated(
          membershipId: membershipId,
          newRole: newRole.value,
        );
      } on AppException catch (e) {
        debugPrint('[ClubRepository] updateMemberRole badge automation: $e');
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> removeMember(String membershipId) async {
    try {
      await _client
          .from(Tables.clubMemberships)
          .update({
            'status': 'inactive',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', membershipId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> suspendMember({
    required String membershipId,
    required String reason,
    required DateTime until,
    required String actionBy,
  }) async {
    try {
      await _client
          .from(Tables.clubMemberships)
          .update({
            'status': 'suspended',
            'suspension_reason': reason,
            'suspended_until': until.toUtc().toIso8601String(),
            'action_by': actionBy,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', membershipId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> banMember({
    required String membershipId,
    required String reason,
    required String actionBy,
  }) async {
    try {
      await _client
          .from(Tables.clubMemberships)
          .update({
            'status': 'banned',
            'ban_reason': reason,
            'action_by': actionBy,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', membershipId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Includes inactive, suspended, and banned records so the club page can show why access is blocked.
  Future<ClubMembershipModel?> getMembershipAnyStatus({
    required String clubId,
    required String profileId,
  }) async {
    try {
      final data = await _client
          .from(Tables.clubMemberships)
          .select()
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .maybeSingle();

      if (data == null) return null;
      return ClubMembershipModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Enforces the max-clubs-per-student limit before submitting an application.
  Future<ClubApplicationModel> applyToClub({
    required String clubId,
    required String profileId,
    String? reason,
    List<String>? skillTags,
    String? portfolioUrl,
    String? commitmentLevel,
    String? desiredRole,
  }) async {
    final club = await getClub(clubId);
    if (club.status == ClubStatus.suspended) {
      throw BusinessRuleException.clubSuspended();
    }
    if (club.status != ClubStatus.active) {
      throw BusinessRuleException.clubNotActive();
    }

    final memberships = await getMyMemberships(profileId);
    if (memberships.length >= AppConstants.maxClubsPerStudent) {
      throw BusinessRuleException.maxClubsReached(
        AppConstants.maxClubsPerStudent,
      );
    }

    try {
      final existing = await _client
          .from(Tables.clubApplication)
          .select()
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .eq('status', 'pending')
          .maybeSingle();

      if (existing != null) {
        throw BusinessRuleException.duplicateApplication();
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }

    final membership = await getMembershipAnyStatus(
      clubId: clubId,
      profileId: profileId,
    );
    if (membership != null) {
      if (membership.status == MembershipStatus.active) {
        throw BusinessRuleException.alreadyMember();
      }
      if (membership.status == MembershipStatus.banned) {
        throw const BusinessRuleException(
          'You have been banned from this club.',
        );
      }
      if (membership.status == MembershipStatus.suspended) {
        throw const BusinessRuleException(
          'Your membership is currently suspended.',
        );
      }
    }

    final expiresAt = DateTime.now()
        .add(Duration(days: AppConstants.applicationExpiryDays))
        .toIso8601String();

    try {
      // The table requires student_id as a foreign key, while queries filter by profile_id.
      final studentData = await _client
          .from(Tables.student)
          .select('id')
          .eq('profile_id', profileId)
          .single();
      final studentId = studentData['id'] as String;

      final data = await _client
          .from(Tables.clubApplication)
          .insert({
            'club_id': clubId,
            'student_id': studentId,
            'profile_id': profileId,
            'status': 'pending',
            'reason': reason,
            'skill_tags': skillTags,
            'portfolio_url': portfolioUrl,
            'commitment_level': commitmentLevel,
            'desired_role': desiredRole,
            'expires_at': expiresAt,
          })
          .select()
          .single();

      return ClubApplicationModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<ClubApplicationModel>> getMyApplications(String profileId) async {
    try {
      final data = await _client
          .from(Tables.clubApplication)
          .select('''
            *,
            club:club(id, name, logo_url, category)
            ''')
          .eq('profile_id', profileId)
          .order('created_at', ascending: false);

      return (data as List)
          .map((e) => ClubApplicationModel.fromJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<ClubApplicationModel>> getPendingApplications(
    String clubId,
  ) async {
    try {
      final data = await _client
          .from(Tables.clubApplication)
          .select('''
            *,
            profile:profile!profile_id(id, full_name, avatar_url, email, interests),
            student:student!student_id(student_id_number, faculty, program, academic_year, semester)
            ''')
          .eq('club_id', clubId)
          .eq('status', 'pending')
          .order('created_at');

      return (data as List)
          .map((e) => ClubApplicationModel.fromJson(e))
          .toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> reviewApplication({
    required String applicationId,
    required bool approved,
    String? rejectionReason,
  }) async {
    try {
      final newStatus = approved
          ? 'approved_pending_student'
          : 'rejected_by_leader';

      await _client
          .from(Tables.clubApplication)
          .update({
            'status': newStatus,
            'rejection_reason': rejectionReason,
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', applicationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> acceptApplication(String applicationId) async {
    try {
      final appData = await _client
          .from(Tables.clubApplication)
          .select()
          .eq('id', applicationId)
          .single();

      final clubId = appData['club_id'] as String;
      final profileId = appData['profile_id'] as String;

      // Reuse an old inactive or banned row instead of creating a duplicate.
      final existing = await _client
          .from(Tables.clubMemberships)
          .select('id')
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .maybeSingle();

      if (existing != null) {
        await _client
            .from(Tables.clubMemberships)
            .update({
              'status': 'active',
              'role': 'member',
              'suspension_reason': null,
              'suspended_until': null,
              'ban_reason': null,
              'action_by': null,
            })
            .eq('id', existing['id'] as String);
        try {
          await BadgeAutomationService.instance.onMembershipActivated(
            profileId: profileId,
          );
        } on AppException catch (e) {
          debugPrint('[ClubRepository] acceptApplication badge automation: $e');
        }
      } else {
        // The memberships table requires student_id as a foreign key.
        final studentData = await _client
            .from(Tables.student)
            .select('id')
            .eq('profile_id', profileId)
            .single();
        final studentId = studentData['id'] as String;

        await _client.from(Tables.clubMemberships).insert({
          'club_id': clubId,
          'student_id': studentId,
          'profile_id': profileId,
          'role': 'member',
          'status': 'active',
        });
        try {
          await BadgeAutomationService.instance.onMembershipActivated(
            profileId: profileId,
          );
        } on AppException catch (e) {
          debugPrint('[ClubRepository] acceptApplication badge automation: $e');
        }
      }

      await _client
          .from(Tables.clubApplication)
          .update({'status': 'accepted'})
          .eq('id', applicationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> declineApplication(String applicationId) async {
    try {
      await _client
          .from(Tables.clubApplication)
          .update({'status': 'rejected_by_student'})
          .eq('id', applicationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<List<Map<String, dynamic>>> getDocuments(String clubId) async {
    try {
      final data = await _client
          .from(Tables.clubDocuments)
          .select()
          .eq('club_id', clubId)
          .order('created_at', ascending: false);

      return (data as List).cast<Map<String, dynamic>>();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> uploadDocument({
    required String clubId,
    required String uploadedById,
    required File file,
    required String documentType,
    required String title,
  }) async {
    final sizeInMB = await file.length() / (1024 * 1024);
    if (sizeInMB > AppConstants.maxDocumentSizeMB) {
      throw ValidationException(
        'Document must be smaller than ${AppConstants.maxDocumentSizeMB}MB',
      );
    }

    try {
      final ext = file.path.split('.').last;
      final path =
          '$clubId/$documentType/${DateTime.now().millisecondsSinceEpoch}.$ext';

      final docMime = switch (ext.toLowerCase()) {
        'pdf' => 'application/pdf',
        'doc' => 'application/msword',
        'docx' =>
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        _ => 'application/octet-stream',
      };

      await SupabaseService.storage
          .from(AppConstants.documentsBucket)
          .upload(
            path,
            file,
            fileOptions: FileOptions(upsert: true, contentType: docMime),
          );

      // Save the storage path instead of a public URL because this bucket is private;
      // temporary signed links are created when opening a file.
      await _client.from(Tables.clubDocuments).insert({
        'club_id': clubId,
        'uploaded_by': uploadedById,
        'document_type': documentType,
        'file_name': title,
        'file_url': path,
        'file_size_mb': sizeInMB,
      });
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Creates a 1-hour link for a private document, handling both storage paths and older full URLs.
  Future<String> getDocumentSignedUrl(String fileUrlOrPath) async {
    String path = fileUrlOrPath;
    const marker = '/object/public/${AppConstants.documentsBucket}/';
    if (fileUrlOrPath.contains(marker)) {
      path = fileUrlOrPath.split(marker).last;
    }

    try {
      return await SupabaseService.storage
          .from(AppConstants.documentsBucket)
          .createSignedUrl(path, 3600); // 1 hour
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<ClubApplicationModel?> getApplicationForClub({
    required String clubId,
    required String profileId,
  }) async {
    try {
      final data = await _client
          .from(Tables.clubApplication)
          .select('*, club:club(id, name, logo_url, category)')
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (data == null) return null;
      final app = ClubApplicationModel.fromJson(data);
      return app.effectiveStatus.isActive ? app : null;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Marks the application as declined by the student instead of deleting it,
  /// so it stays in history and they can re-apply.
  Future<void> cancelApplication(String applicationId) async {
    try {
      await _client
          .from(Tables.clubApplication)
          .update({'status': 'rejected_by_student'})
          .eq('id', applicationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Presidents cannot leave until they transfer leadership to someone else.
  Future<void> leaveClub({
    required String membershipId,
    required MembershipRole currentRole,
  }) async {
    if (currentRole == MembershipRole.president) {
      throw BusinessRuleException(
        'Presidents must transfer leadership before leaving.',
      );
    }
    try {
      await _client
          .from(Tables.clubMemberships)
          .update({'status': 'inactive'})
          .eq('id', membershipId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> deleteDocument(String documentId) async {
    try {
      await _client.from(Tables.clubDocuments).delete().eq('id', documentId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> debugGrantRole({
    required String clubId,
    required String profileId,
    required MembershipRole role,
  }) async {
    try {
      final existing = await _client
          .from(Tables.clubMemberships)
          .select('id')
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .maybeSingle();

      if (existing != null) {
        await _client
            .from(Tables.clubMemberships)
            .update({'role': role.value, 'status': 'active'})
            .eq('id', existing['id'] as String);
      } else {
        // The memberships table requires student_id as a foreign key.
        final studentData = await _client
            .from(Tables.student)
            .select('id')
            .eq('profile_id', profileId)
            .single();
        final studentId = studentData['id'] as String;

        await _client.from(Tables.clubMemberships).insert({
          'club_id': clubId,
          'student_id': studentId,
          'profile_id': profileId,
          'role': role.value,
          'status': 'active',
        });
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> debugRemoveMembership({
    required String clubId,
    required String profileId,
  }) async {
    try {
      await _client
          .from(Tables.clubMemberships)
          .delete()
          .eq('club_id', clubId)
          .eq('profile_id', profileId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<String> uploadClubImage({
    required String clubId,
    required File file,
    required String type, // 'logo' or 'banner'
  }) async {
    try {
      final ext = file.path.split('.').last.toLowerCase();
      final path =
          '$clubId/$type/${DateTime.now().millisecondsSinceEpoch}.$ext';

      final contentType = switch (ext) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        'heic' => 'image/heic',
        'heif' => 'image/heif',
        _ => 'image/jpeg',
      };

      await SupabaseService.storage
          .from(AppConstants.clubImagesBucket)
          .upload(
            path,
            file,
            fileOptions: FileOptions(upsert: true, contentType: contentType),
          );

      return SupabaseService.storage
          .from(AppConstants.clubImagesBucket)
          .getPublicUrl(path);
    } on StorageException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> updateClubInfo({
    required String clubId,
    String? description,
    String? logoUrl,
    String? bannerUrl,
  }) async {
    final updates = <String, dynamic>{
      'description': ?description,
      'logo_url': ?logoUrl,
      'banner_url': ?bannerUrl,
    };
    if (updates.isEmpty) return;
    try {
      await _client.from(Tables.club).update(updates).eq('id', clubId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  Future<void> initiateLeadershipTransfer({
    required String clubId,
    required String fromProfileId,
    required String toProfileId,
  }) async {
    try {
      await _client.from(Tables.leadershipTransferRequest).insert({
        'club_id': clubId,
        'requested_by_id': fromProfileId,
        'transfer_to_id': toProfileId,
        'status': 'pending',
      });
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Database index prevents more than one pending appeal per user and club.
  Future<void> submitSuspensionAppeal({
    required String clubId,
    required String profileId,
    required String reason,
  }) async {
    try {
      await _client.from(Tables.clubAppeals).insert({
        'club_id': clubId,
        'submitted_by': profileId,
        'reason': reason,
        'status': 'pending',
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        // Postgres 23505 means they already have a pending appeal.
        throw const BusinessRuleException(
          'You already have a pending appeal for this club',
        );
      }
      throw NetworkException.serverError(e.message);
    }
  }

  Future<ClubAppealModel?> getPendingAppeal({
    required String clubId,
    required String profileId,
  }) async {
    try {
      final data = await _client
          .from(Tables.clubAppeals)
          .select()
          .eq('club_id', clubId)
          .eq('submitted_by', profileId)
          .eq('status', 'pending')
          .maybeSingle();
      return data != null
          ? ClubAppealModel.fromJson(data as Map<String, dynamic>)
          : null;
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }
}
