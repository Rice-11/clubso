/// Club repository for CLUBSO mobile app.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../badges/services/services.dart';
import '../models/club_appeal_model.dart';
import '../models/club_application_model.dart';
import '../models/club_membership_model.dart';
import '../models/club_model.dart';

/// Repository for all club-related Supabase operations.
class ClubRepository {
  ClubRepository._();
  static final ClubRepository instance = ClubRepository._();

  SupabaseClient get _client => SupabaseService.client;

  // ─────────────────────────────────────────
  // Discovery
  // ─────────────────────────────────────────

  /// Returns all active clubs for [universityId].
  ///
  /// Optionally filter by [category] or [searchQuery].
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

  /// Returns a single club by [clubId].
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

  /// Returns the latest computed health score for [clubId].
  ///
  /// Uses the server-side `calculate_all_club_health` RPC so the dashboard
  /// reflects live analytics instead of relying only on the persisted column.
  Future<int> getLiveHealthScore(String clubId) async {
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

      final score = (clubRow['score'] as num?)?.toDouble();
      if (score == null) {
        throw NetworkException.serverError(
          'Missing score value from health RPC for club $clubId',
        );
      }

      return score.round().clamp(0, 100);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Membership
  // ─────────────────────────────────────────

  /// Returns memberships for [profileId] (the student's clubs).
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

  /// Returns membership for [profileId] in [clubId], or null if not a member.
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

  /// Returns all active members for [clubId].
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

  /// Promotes or demotes a member's role in a club.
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

  /// Kicks a member from a club (sets status to inactive).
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

  /// Suspends a member for a specific period with a reason.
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

  /// Permanently bans a member from the club.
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

  /// Returns membership for [profileId] in [clubId] regardless of status.
  /// Used to check if user is suspended/banned on the club detail page.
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

  // ─────────────────────────────────────────
  // Applications
  // ─────────────────────────────────────────

  /// Submits an application for [profileId] to join [clubId].
  ///
  /// Enforces [AppConstants.maxClubsPerStudent] business rule.
  Future<ClubApplicationModel> applyToClub({
    required String clubId,
    required String profileId,
    String? reason,
    List<String>? skillTags,
    String? portfolioUrl,
    String? commitmentLevel,
    String? desiredRole,
  }) async {
    // Check club is active before accepting applications
    final club = await getClub(clubId);
    if (club.status == ClubStatus.suspended) {
      throw BusinessRuleException.clubSuspended();
    }
    if (club.status != ClubStatus.active) {
      throw BusinessRuleException.clubNotActive();
    }

    // Check existing membership count
    final memberships = await getMyMemberships(profileId);
    if (memberships.length >= AppConstants.maxClubsPerStudent) {
      throw BusinessRuleException.maxClubsReached(
        AppConstants.maxClubsPerStudent,
      );
    }

    // Check for duplicate pending application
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

    // Check already a member, suspended, or banned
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
      // DB requires student_id (FK → student.id); profile_id added for queries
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

  /// Returns all applications submitted by [profileId].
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

  /// Returns pending applications for [clubId] (leader view).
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

  /// Leader approves or rejects an application.
  ///
  /// On approval, creates a membership row automatically.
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

  /// Student accepts an approved application (creates or reactivates membership).
  Future<void> acceptApplication(String applicationId) async {
    try {
      // Fetch the application to get club/profile IDs
      final appData = await _client
          .from(Tables.clubApplication)
          .select()
          .eq('id', applicationId)
          .single();

      final clubId = appData['club_id'] as String;
      final profileId = appData['profile_id'] as String;

      // Check if a membership row already exists (inactive/banned from a previous stint)
      final existing = await _client
          .from(Tables.clubMemberships)
          .select('id')
          .eq('club_id', clubId)
          .eq('profile_id', profileId)
          .maybeSingle();

      if (existing != null) {
        // Reactivate the existing row instead of inserting a duplicate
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
        // Look up student.id (required FK on club_memberships)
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

      // Update application status
      await _client
          .from(Tables.clubApplication)
          .update({'status': 'accepted'})
          .eq('id', applicationId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Student declines an approved application.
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

  // ─────────────────────────────────────────
  // Documents
  // ─────────────────────────────────────────

  /// Returns all documents for [clubId].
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

  /// Uploads a club document and records it in the DB.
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

      // Store the storage path (not a public URL) — the bucket is private.
      // A signed URL is generated on-demand when the file is opened.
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

  /// Returns a signed URL (1-hour expiry) for a private document.
  ///
  /// Accepts either a raw storage path (new rows) or a full Supabase Storage
  /// URL (legacy rows that were stored before this fix).
  Future<String> getDocumentSignedUrl(String fileUrlOrPath) async {
    // Extract bare storage path whether the field holds a full URL or a path.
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

  // ─────────────────────────────────────────
  // Application helpers
  // ─────────────────────────────────────────

  /// Returns the most recent active application (pending or
  /// approved_pending_student) for [profileId] to [clubId], or null.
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

  /// Marks a pending application as rejected_by_student (student-initiated cancel).
  /// Soft-delete so the record appears in history and the student can re-apply.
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

  // ─────────────────────────────────────────
  // Leave Club
  // ─────────────────────────────────────────

  /// Student leaves a club by setting membership status to 'inactive'.
  ///
  /// Presidents cannot leave — they must transfer leadership first.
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

  // ─────────────────────────────────────────
  // Delete Document
  // ─────────────────────────────────────────

  /// Deletes a club document by [documentId].
  Future<void> deleteDocument(String documentId) async {
    try {
      await _client.from(Tables.clubDocuments).delete().eq('id', documentId);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Leadership transfer
  // ─────────────────────────────────────────

  // ─────────────────────────────────────────
  // DEBUG helpers (only called from kDebugMode paths)
  // ─────────────────────────────────────────

  /// Creates or updates membership so [profileId] has [role] in [clubId].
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
        // Look up student.id (required FK on club_memberships)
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

  /// Removes all memberships for [profileId] in [clubId].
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

  // ─────────────────────────────────────────
  // Club profile editing
  // ─────────────────────────────────────────

  /// Uploads a logo or banner image for [clubId] and returns the public URL.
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

  /// Updates editable club fields (description, logo_url, banner_url).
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

  /// Creates a leadership transfer request.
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

  // ─────────────────────────────────────────
  // Club Suspension Appeals
  // ─────────────────────────────────────────

  /// Submits a suspension appeal for [clubId] on behalf of [profileId].
  ///
  /// The unique index prevents duplicate pending appeals.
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
        // Unique constraint violation — duplicate pending appeal
        throw const BusinessRuleException(
          'You already have a pending appeal for this club',
        );
      }
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns the user's pending appeal for [clubId], or null.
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
