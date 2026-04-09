/// Club Registry Service for CLUBSO.
///
/// Handles all Supabase data operations for the Club Registry & Directory.
/// This is the data-fetching layer (Tier 3) — no UI logic here.
///
/// FR 2.0: Club Registry & Directory.
library;

import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/models/membership_model.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service for club registry data operations.
///
/// Usage:
/// ```dart
/// final service = ClubRegistryService();
/// final clubs = await service.fetchClubs();
/// final detail = await service.fetchClubDetail('club-uuid');
/// ```
class ClubRegistryService {
  static const String _adminListSelectColumnsWithFaculty =
      'id, name, category, faculty_id, status, member_count, created_at, university_id';
  static const String _adminListSelectColumnsWithoutFaculty =
      'id, name, category, status, member_count, created_at, university_id';

  // ============================================================
  // Club Fetching
  // ============================================================

  /// Fetch all active clubs.
  Future<List<ClubModel>> fetchClubs() async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select().eq('status', 'active').order('name');

    return (response as List)
        .map((json) => ClubModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Fetch clubs filtered by category and/or faculty.
  ///
  /// - [category]: Filter by club category (e.g. 'Academic', 'Sports').
  ///   Pass `null` or 'All' to skip this filter.
  /// - [facultyId]: Filter by faculty ID. Only relevant for Academic clubs.
  ///   Pass `null` to skip this filter.
  Future<List<ClubModel>> fetchClubsByFilter({
    String? category,
    String? facultyId,
  }) async {
    var query = SupabaseService.from(
      Tables.club,
    ).select().eq('status', 'active');

    if (category != null && category != 'All') {
      query = query.eq('category', category);
    }

    if (facultyId != null) {
      query = query.eq('faculty_id', facultyId);
    }

    final response = await query.order('name');

    return (response as List)
        .map((json) => ClubModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Fetch a single club's details by ID.
  Future<ClubModel?> fetchClubDetail(String clubId) async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select().eq('id', clubId).maybeSingle();

    if (response == null) return null;
    return ClubModel.fromJson(response);
  }

  // ============================================================
  // Membership Operations
  // ============================================================

  /// Fetch Exco (executive committee) members for a club.
  ///
  /// Returns active members with Exco roles, joined with profile data.
  Future<List<MembershipModel>> fetchExcoMembers(String clubId) async {
    final response = await SupabaseService.from(Tables.clubMemberships)
        .select('*, profile:student_id(full_name, avatar_url)')
        .eq('club_id', clubId)
        .eq('status', 'active')
        .neq('role', 'member')
        .order('role');

    return (response as List)
        .map((json) => MembershipModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Fetch the member count for a club (active members only).
  Future<int> fetchMemberCount(String clubId) async {
    final response = await SupabaseService.from(
      Tables.clubMemberships,
    ).select('id').eq('club_id', clubId).eq('status', 'active');

    return (response as List).length;
  }

  /// Get the current user's membership for a specific club.
  ///
  /// Returns `null` if the user is not a member.
  Future<MembershipModel?> getMembership({
    required String clubId,
    required String studentId,
  }) async {
    final response = await SupabaseService.from(
      Tables.clubMemberships,
    ).select().eq('club_id', clubId).eq('student_id', studentId).maybeSingle();

    if (response == null) return null;
    return MembershipModel.fromJson(response);
  }

  /// Join a club — creates a pending membership record.
  ///
  /// Returns the created [MembershipModel].
  /// Throws if the user is already a member.
  Future<MembershipModel> joinClub({
    required String clubId,
    required String studentId,
  }) async {
    // Check for existing membership first
    final existing = await getMembership(clubId: clubId, studentId: studentId);

    if (existing != null) {
      throw Exception(
        'You already have a ${existing.status} membership for this club.',
      );
    }

    final response = await SupabaseService.from(Tables.clubMemberships)
        .insert({
          'club_id': clubId,
          'student_id': studentId,
          'role': 'member',
          'status': 'active',
          'joined_at': DateTime.now().toIso8601String(),
        })
        .select()
        .single();

    return MembershipModel.fromJson(response);
  }

  // ============================================================
  // Student Profile (for faculty check)
  // ============================================================

  /// Fetch the student's faculty from the `student` table.
  ///
  /// Used for Academic Integrity validation — ensures students
  /// can only join Academic clubs matching their faculty.
  Future<String?> fetchStudentFaculty(String profileId) async {
    final response = await SupabaseService.from(
      Tables.student,
    ).select('faculty').eq('profile_id', profileId).maybeSingle();

    if (response == null) return null;
    return response['faculty'] as String?;
  }

  // ============================================================
  // Admin: Club Management
  // ============================================================

  /// Check if a club name already exists (case-insensitive).
  ///
  /// Returns `true` if a club with the same name already exists.
  /// Used to prevent duplicate club registrations.
  Future<bool> checkDuplicateClubName(String name) async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select('id').ilike('name', name).maybeSingle();

    return response != null;
  }

  /// Register a new club in the system.
  ///
  /// This is a Super Admin action. The method:
  /// 1. Checks for duplicate club names.
  /// 2. Inserts a new row into the `club` table.
  /// 3. Returns the created [ClubModel].
  ///
  /// Throws if the club name is already taken.
  Future<ClubModel> registerNewClub({
    required String name,
    required String category,
    String? description,
    String? facultyId,
    required String status,
  }) async {
    // Duplicate guard
    final isDuplicate = await checkDuplicateClubName(name);
    if (isDuplicate) {
      throw Exception(
        'A club named "$name" already exists. Please choose a different name.',
      );
    }

    // Auto-resolve university_id (required NOT NULL column)
    final uniRow = await SupabaseService.from(
      Tables.universities,
    ).select('id').limit(1).maybeSingle();

    if (uniRow == null) {
      throw Exception(
        'No university found. Please configure a university first.',
      );
    }
    final universityId = uniRow['id'] as String;

    // Auto-resolve owner_id and created_by_id from the current admin
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) {
      throw Exception('Not authenticated. Please sign in first.');
    }

    final profileRow = await SupabaseService.from(
      Tables.profile,
    ).select('id').eq('user_id', userId).maybeSingle();

    if (profileRow == null) {
      throw Exception('Admin profile not found.');
    }
    final adminProfileId = profileRow['id'] as String;

    final payload = <String, dynamic>{
      'name': name,
      'category': category,
      'status': status,
      'university_id': universityId,
      'owner_id': adminProfileId,
      'created_by_id': adminProfileId,
      'created_at': DateTime.now().toIso8601String(),
    };

    if (description != null && description.isNotEmpty) {
      payload['description'] = description;
    }
    // Note: faculty_id column does not exist in the club table yet.
    // Faculty association requires a DB migration to add the column.

    final response = await SupabaseService.from(
      Tables.club,
    ).insert(payload).select().single();

    return ClubModel.fromJson(response);
  }

  /// Fetch all clubs regardless of status (for admin dashboard).
  Future<List<ClubModel>> fetchAllClubs() async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select().order('name');

    return (response as List)
        .map((json) => ClubModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Fetch all clubs for one university (admin-scoped, lightweight projection).
  Future<List<ClubModel>> fetchAllClubsForUniversity({
    required String universityId,
  }) async {
    try {
      return await _fetchAllClubsForUniversityInternal(
        universityId: universityId,
        includeFacultyColumn: true,
      );
    } on PostgrestException catch (e) {
      if (!_isMissingFacultyColumnError(e)) rethrow;
      return await _fetchAllClubsForUniversityInternal(
        universityId: universityId,
        includeFacultyColumn: false,
      );
    }
  }

  /// Fetch one page of clubs for registry rendering.
  ///
  /// Uses server-side filtering, sorting, and range windowing to avoid loading
  /// the full club table when the registry is opened.
  Future<PaginatedClubResult> fetchAdminClubsPage({
    required String universityId,
    required int pageIndex,
    required int pageSize,
    required String sortBy,
    required bool ascending,
    String searchQuery = '',
  }) async {
    if (pageIndex < 0) {
      throw ArgumentError.value(pageIndex, 'pageIndex', 'Must be >= 0');
    }
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be > 0');
    }

    try {
      return await _fetchAdminClubsPageInternal(
        universityId: universityId,
        pageIndex: pageIndex,
        pageSize: pageSize,
        searchQuery: searchQuery,
        sortBy: sortBy,
        ascending: ascending,
        includeFacultyColumn: true,
      );
    } on PostgrestException catch (e) {
      if (!_isMissingFacultyColumnError(e)) rethrow;
      return await _fetchAdminClubsPageInternal(
        universityId: universityId,
        pageIndex: pageIndex,
        pageSize: pageSize,
        searchQuery: searchQuery,
        sortBy: sortBy,
        ascending: ascending,
        includeFacultyColumn: false,
      );
    }
  }

  Future<List<ClubModel>> _fetchAllClubsForUniversityInternal({
    required String universityId,
    required bool includeFacultyColumn,
  }) async {
    final response = await SupabaseService.from(Tables.club)
        .select(_adminSelectColumns(includeFacultyColumn))
        .eq('university_id', universityId)
        .order('name');

    return _mapClubRows(response);
  }

  Future<PaginatedClubResult> _fetchAdminClubsPageInternal({
    required String universityId,
    required int pageIndex,
    required int pageSize,
    required String sortBy,
    required bool ascending,
    required String searchQuery,
    required bool includeFacultyColumn,
  }) async {
    final normalizedQuery = searchQuery.trim();
    final offset = pageIndex * pageSize;
    final upperBound = offset + pageSize - 1;

    var countQuery = SupabaseService.from(
      Tables.club,
    ).select('id').eq('university_id', universityId);

    var dataQuery = SupabaseService.from(Tables.club)
        .select(_adminSelectColumns(includeFacultyColumn))
        .eq('university_id', universityId);

    if (normalizedQuery.isNotEmpty) {
      final escaped = _escapeOrFilterValue(normalizedQuery);
      final searchFilter = includeFacultyColumn
          ? 'name.ilike.%$escaped%,category.ilike.%$escaped%,faculty_id.ilike.%$escaped%'
          : 'name.ilike.%$escaped%,category.ilike.%$escaped%';
      countQuery = countQuery.or(searchFilter);
      dataQuery = dataQuery.or(searchFilter);
    }

    final totalCount = (await countQuery.count(CountOption.exact)).count;
    final response = await dataQuery
        .order(sortBy, ascending: ascending)
        .range(offset, upperBound);

    return PaginatedClubResult(
      clubs: _mapClubRows(response),
      totalCount: totalCount,
    );
  }

  String _adminSelectColumns(bool includeFacultyColumn) {
    return includeFacultyColumn
        ? _adminListSelectColumnsWithFaculty
        : _adminListSelectColumnsWithoutFaculty;
  }

  List<ClubModel> _mapClubRows(dynamic response) {
    return (response as List)
        .map((json) => ClubModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  bool _isMissingFacultyColumnError(PostgrestException error) {
    final errorCode = error.code?.toString() ?? '';
    final message = error.message.toLowerCase();
    final isUndefinedColumn =
        errorCode == '42703' || message.contains('does not exist');
    return isUndefinedColumn && message.contains('faculty_id');
  }

  String _escapeOrFilterValue(String value) {
    return value.replaceAll(',', r'\,');
  }
}

/// Result model for paginated club listing.
class PaginatedClubResult {
  final List<ClubModel> clubs;
  final int totalCount;

  const PaginatedClubResult({required this.clubs, required this.totalCount});
}
