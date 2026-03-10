/// Badge repository for CLUBSO mobile app.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/badge_model.dart';

/// Repository for badge definitions and earned badges.
class BadgeRepository {
  BadgeRepository._();
  static final BadgeRepository instance = BadgeRepository._();

  SupabaseClient get _client => SupabaseService.client;

  // ─────────────────────────────────────────
  // Badge definitions
  // ─────────────────────────────────────────

  /// Returns all available badge definitions.
  Future<List<BadgeModel>> getAllBadges() async {
    try {
      final data = await _client
          .from(Tables.badges)
          .select()
          .order('category')
          .order('name');

      return (data as List).map((e) => BadgeModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Earned badges
  // ─────────────────────────────────────────

  /// Resolves the student row id for a given [profileId].
  Future<String?> _getStudentId(String profileId) async {
    final row = await _client
        .from(Tables.student)
        .select('id')
        .eq('profile_id', profileId)
        .maybeSingle();
    return row?['id'] as String?;
  }

  /// Returns all badges earned by [profileId].
  Future<List<EarnedBadgeModel>> getEarnedBadges(String profileId) async {
    try {
      // The earned_badges table uses student_id (seed-script schema).
      final studentId = await _getStudentId(profileId);
      if (studentId == null) return [];

      final data = await _client
          .from(Tables.earnedBadges)
          .select(
            '*, badge:badges(id, name, description, category, icon_url, rarity, is_stackable)',
          )
          .eq('student_id', studentId)
          .order('earned_at', ascending: false);

      return (data as List).map((e) => EarnedBadgeModel.fromJson(e)).toList();
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns earned badge for a specific [badgeId] and [profileId].
  ///
  /// Returns null if not yet earned.
  Future<EarnedBadgeModel?> getEarnedBadge({
    required String profileId,
    required String badgeId,
  }) async {
    try {
      final studentId = await _getStudentId(profileId);
      if (studentId == null) return null;

      final data = await _client
          .from(Tables.earnedBadges)
          .select(
            '*, badge:badges(id, name, description, category, icon_url, rarity, is_stackable)',
          )
          .eq('student_id', studentId)
          .eq('badge_id', badgeId)
          .maybeSingle();

      if (data == null) return null;
      return EarnedBadgeModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  // ─────────────────────────────────────────
  // Award
  // ─────────────────────────────────────────

  /// Awards [badgeId] to [profileId].
  ///
  /// - Non-stackable badges: silently no-ops if already earned.
  /// - Stackable badges: increments [count] on the existing row, or inserts
  ///   a new row with count=1 on first earn.
  Future<void> awardBadge({
    required String profileId,
    required String badgeId,
    String? awardedForId,
    String? awardedForType,
  }) async {
    final studentId = await _getStudentId(profileId);
    if (studentId == null) return;

    try {
      // Fetch the badge definition to determine stackability.
      final badgeData = await _client
          .from(Tables.badges)
          .select('is_stackable')
          .eq('id', badgeId)
          .maybeSingle();
      if (badgeData == null) return;
      final isStackable = badgeData['is_stackable'] as bool? ?? false;

      // Look up an existing earned row for this student+badge.
      final existing = await _client
          .from(Tables.earnedBadges)
          .select('id, count')
          .eq('student_id', studentId)
          .eq('badge_id', badgeId)
          .maybeSingle();

      if (existing != null) {
        // Non-stackable: already earned — nothing to do.
        if (!isStackable) return;

        // Stackable: increment the count on the existing row.
        final currentCount = existing['count'] as int? ?? 1;
        await _client
            .from(Tables.earnedBadges)
            .update({'count': currentCount + 1})
            .eq('id', existing['id'] as String);
      } else {
        // First time earning this badge — insert fresh row.
        await _client.from(Tables.earnedBadges).insert({
          'student_id': studentId,
          'badge_id': badgeId,
          'earned_at': DateTime.now().toUtc().toIso8601String(),
          'count': 1,
          'is_visible': true,
          'is_showcased': false,
        });
      }
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Returns a badge by its [name] (used internally for badge lookup by key).
  Future<BadgeModel?> getBadgeByName(String name) async {
    try {
      final data = await _client
          .from(Tables.badges)
          .select()
          .eq('name', name)
          .maybeSingle();

      if (data == null) return null;
      return BadgeModel.fromJson(data);
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }
}
