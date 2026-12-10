library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/services/supabase_service.dart';
import '../models/badge_model.dart';

class BadgeAwardResult {
  const BadgeAwardResult({
    required this.profileId,
    required this.badgeId,
    required this.badgeName,
    required this.isStackable,
    required this.previousCount,
    required this.newCount,
  });

  final String profileId;
  final String badgeId;
  final String badgeName;
  final bool isStackable;
  final int previousCount;
  final int newCount;

  bool get isFirstEarn => previousCount == 0 && newCount > 0;
}

class BadgeRepository {
  BadgeRepository._();
  static final BadgeRepository instance = BadgeRepository._();

  SupabaseClient get _client => SupabaseService.client;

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

  Future<String?> _getStudentId(String profileId) async {
    final row = await _client
        .from(Tables.student)
        .select('id')
        .eq('profile_id', profileId)
        .maybeSingle();
    return row?['id'] as String?;
  }

  Future<List<EarnedBadgeModel>> getEarnedBadges(String profileId) async {
    try {
      // earned_badges links to student_id instead of profile_id.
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

  Future<BadgeAwardResult?> _awardBadgeInternal({
    required String profileId,
    required String badgeId,
    required bool incrementStackable,
  }) async {
    final studentId = await _getStudentId(profileId);
    if (studentId == null) return null;

    try {
      final badgeData = await _client
          .from(Tables.badges)
          .select('id, name, is_stackable')
          .eq('id', badgeId)
          .maybeSingle();
      if (badgeData == null) return null;

      final badgeName = badgeData['name'] as String? ?? 'Badge';
      final isStackable = badgeData['is_stackable'] as bool? ?? false;

      final existing = await _client
          .from(Tables.earnedBadges)
          .select('id, count')
          .eq('student_id', studentId)
          .eq('badge_id', badgeId)
          .maybeSingle();

      if (existing != null) {
        if (!isStackable || !incrementStackable) return null;

        final currentCount = existing['count'] as int? ?? 1;
        final nextCount = currentCount + 1;
        await _client
            .from(Tables.earnedBadges)
            .update({'count': nextCount})
            .eq('id', existing['id'] as String);

        return BadgeAwardResult(
          profileId: profileId,
          badgeId: badgeId,
          badgeName: badgeName,
          isStackable: isStackable,
          previousCount: currentCount,
          newCount: nextCount,
        );
      }

      await _client.from(Tables.earnedBadges).insert({
        'student_id': studentId,
        'profile_id': profileId,
        'badge_id': badgeId,
        'earned_at': DateTime.now().toUtc().toIso8601String(),
        'count': 1,
        'is_visible': true,
        'is_showcased': false,
      });

      return BadgeAwardResult(
        profileId: profileId,
        badgeId: badgeId,
        badgeName: badgeName,
        isStackable: isStackable,
        previousCount: 0,
        newCount: 1,
      );
    } on PostgrestException catch (e) {
      throw NetworkException.serverError(e.message);
    }
  }

  /// Gives a badge to a student; repeatable badges increase their count instead of duplicating.
  Future<void> awardBadge({
    required String profileId,
    required String badgeId,
    String? awardedForId,
    String? awardedForType,
  }) async {
    await _awardBadgeInternal(
      profileId: profileId,
      badgeId: badgeId,
      incrementStackable: true,
    );
  }

  /// Gives a badge and returns what changed, or null if the student already has it.
  Future<BadgeAwardResult?> awardBadgeWithResult({
    required String profileId,
    required String badgeId,
    bool incrementStackable = true,
  }) async {
    return _awardBadgeInternal(
      profileId: profileId,
      badgeId: badgeId,
      incrementStackable: incrementStackable,
    );
  }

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

  Future<BadgeAwardResult?> awardBadgeByNameWithResult({
    required String profileId,
    required String badgeName,
    bool incrementStackable = true,
  }) async {
    final badge = await getBadgeByName(badgeName);
    if (badge == null) return null;
    return awardBadgeWithResult(
      profileId: profileId,
      badgeId: badge.id,
      incrementStackable: incrementStackable,
    );
  }

  /// Gives a badge once without increasing the count if already earned.
  Future<BadgeAwardResult?> ensureBadgeByName({
    required String profileId,
    required String badgeName,
  }) async {
    return awardBadgeByNameWithResult(
      profileId: profileId,
      badgeName: badgeName,
      incrementStackable: false,
    );
  }
}
