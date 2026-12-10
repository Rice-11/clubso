import 'package:clubso/core/constants/supabase_constants.dart';
import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/models/membership_model.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClubRegistryService {
  static const String _adminListSelectColumnsWithFaculty =
      'id, name, category, faculty_id, status, member_count, created_at, university_id';
  static const String _adminListSelectColumnsWithoutFaculty =
      'id, name, category, status, member_count, created_at, university_id';

  Future<List<ClubModel>> fetchClubs() async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select().eq('status', 'active').order('name');

    return (response as List)
        .map((json) => ClubModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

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

  Future<ClubModel?> fetchClubDetail(String clubId) async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select().eq('id', clubId).maybeSingle();

    if (response == null) return null;
    return ClubModel.fromJson(response);
  }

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

  Future<int> fetchMemberCount(String clubId) async {
    final response = await SupabaseService.from(
      Tables.clubMemberships,
    ).select('id').eq('club_id', clubId).eq('status', 'active');

    return (response as List).length;
  }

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

  Future<MembershipModel> joinClub({
    required String clubId,
    required String studentId,
  }) async {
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

  /// Used to make sure students only join academic clubs in their own faculty.
  Future<String?> fetchStudentFaculty(String profileId) async {
    final response = await SupabaseService.from(
      Tables.student,
    ).select('faculty').eq('profile_id', profileId).maybeSingle();

    if (response == null) return null;
    return response['faculty'] as String?;
  }

  Future<bool> checkDuplicateClubName(String name) async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select('id').ilike('name', name).maybeSingle();

    return response != null;
  }

  Future<ClubModel> registerNewClub({
    required String name,
    required String category,
    required String universityId,
    required String adminProfileId,
    String? description,
    String? facultyId,
    required String status,
  }) async {
    final isDuplicate = await checkDuplicateClubName(name);
    if (isDuplicate) {
      throw Exception(
        'A club named "$name" already exists. Please choose a different name.',
      );
    }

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
    // The club table does not have a faculty_id column yet, so ignore facultyId for now.

    final response = await SupabaseService.from(
      Tables.club,
    ).insert(payload).select().single();

    return ClubModel.fromJson(response);
  }

  Future<List<ClubModel>> fetchAllClubs() async {
    final response = await SupabaseService.from(
      Tables.club,
    ).select().order('name');

    return (response as List)
        .map((json) => ClubModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }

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

  /// Loads one page at a time on the server so opening the list does not fetch every club.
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

class PaginatedClubResult {
  final List<ClubModel> clubs;
  final int totalCount;

  const PaginatedClubResult({required this.clubs, required this.totalCount});
}
