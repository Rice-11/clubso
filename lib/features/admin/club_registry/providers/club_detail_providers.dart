/// Club Detail Providers — Admin view for individual clubs.
///
/// Fetches club metadata, members, events, and documents.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/models/club_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../dashboard/providers/admin_session_provider.dart';

/// Data class for a club member entry.
class ClubMemberSummary {
  final String id;
  final String name;
  final String? role;
  final String? avatarUrl;

  ClubMemberSummary({
    required this.id,
    required this.name,
    this.role,
    this.avatarUrl,
  });

  factory ClubMemberSummary.fromJson(Map<String, dynamic> json) {
    return ClubMemberSummary(
      id: json['id'] as String,
      name: json['full_name'] as String? ?? 'Unknown',
      role: json['role'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

/// Data class for a club event entry.
class ClubEventSummary {
  final String id;
  final String title;
  final DateTime startTime;
  final String status;

  ClubEventSummary({
    required this.id,
    required this.title,
    required this.startTime,
    required this.status,
  });

  factory ClubEventSummary.fromJson(Map<String, dynamic> json) {
    return ClubEventSummary(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Untitled',
      startTime: DateTime.parse(json['start_time'] as String),
      status: json['status'] as String? ?? 'draft',
    );
  }
}

/// Fetches detailed club information.
final clubDetailProvider =
    FutureProvider.autoDispose.family<ClubModel?, String>((ref, clubId) async {
  try {
    final response = await SupabaseService.from(Tables.club)
        .select()
        .eq('id', clubId)
        .maybeSingle();

    if (response == null) return null;
    return ClubModel.fromJson(response as Map<String, dynamic>);
  } catch (e) {
    throw Exception('Failed to load club details: $e');
  }
});

/// Fetches club members (leaders/officers).
final clubMembersProvider = FutureProvider.autoDispose
    .family<List<ClubMemberSummary>, String>((ref, clubId) async {
  try {
    final response = await SupabaseService.from(Tables.clubMemberships)
        .select('role, profile:profile!profile_id(id, full_name, avatar_url)')
        .eq('club_id', clubId)
        .eq('status', 'active')
        .order('joined_at', ascending: true);

    return (response as List)
        .map((e) {
          final profile = e['profile'] as Map<String, dynamic>?;
          if (profile == null) return null;
          return ClubMemberSummary(
            id: profile['id'] as String,
            name: profile['full_name'] as String? ?? 'Unknown',
            role: e['role'] as String?,
            avatarUrl: profile['avatar_url'] as String?,
          );
        })
        .whereType<ClubMemberSummary>()
        .toList();
  } catch (e) {
    throw Exception('Failed to load club members: $e');
  }
});

/// Fetches club events (last 10, newest first).
final clubEventsProvider = FutureProvider.autoDispose
    .family<List<ClubEventSummary>, String>((ref, clubId) async {
  try {
    final response = await SupabaseService.from(Tables.event)
        .select('id, title, start_time, status')
        .eq('club_id', clubId)
        .order('start_time', ascending: false)
        .limit(10);

    return (response as List)
        .map((e) => ClubEventSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (e) {
    throw Exception('Failed to load club events: $e');
  }
});

/// Fetches club documents (constitution, reports, etc.).
final clubDocumentsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, clubId) async {
  try {
    final response = await SupabaseService.from(Tables.clubDocuments)
        .select('id, file_name, document_type, created_at, file_url')
        .eq('club_id', clubId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  } catch (e) {
    throw Exception('Failed to load club documents: $e');
  }
});
