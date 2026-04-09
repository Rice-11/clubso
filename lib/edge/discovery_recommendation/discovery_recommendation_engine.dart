/// Pure recommendation ranking for Discovery clubs/events.
library;

import '../../core/constants/constants.dart';
import '../../features/mobile/club/models/club_model.dart';
import '../../features/mobile/event/models/event_model.dart';

/// Deterministic ranking utility for discovery suggestions.
///
/// Notes:
/// - Pure Dart (no I/O): safe to call from providers/screens.
/// - Interest match is the primary signal.
/// - Events additionally favor near-term freshness because the feed changes fast.
abstract final class DiscoveryRecommendationEngine {
  static List<ClubModel> rankClubs({
    required List<ClubModel> clubs,
    required List<String> interests,
    Set<String> excludedClubIds = const {},
    String personalizationSeed = '',
  }) {
    final normalizedInterests = InterestCatalog.normalizedInterestSet(
      interests,
    );
    final interestKeywords = InterestCatalog.keywordsForInterests(interests);

    final scored = [
      for (final club in clubs)
        if (!excludedClubIds.contains(club.id))
          () {
            final clubScore = _clubScore(
              club: club,
              normalizedInterests: normalizedInterests,
              interestKeywords: interestKeywords,
            );
            return (
              club: club,
              score:
                  clubScore.score +
                  _personalizationBoost(
                    seed: personalizationSeed,
                    itemId: club.id,
                    maxScore: clubScore.hasInterestSignal ? 2.0 : 8.0,
                  ),
            );
          }(),
    ];

    scored.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;

      final memberCmp = b.club.memberCount.compareTo(a.club.memberCount);
      if (memberCmp != 0) return memberCmp;

      return a.club.name.toLowerCase().compareTo(b.club.name.toLowerCase());
    });

    return scored.map((entry) => entry.club).toList();
  }

  static List<EventModel> rankEvents({
    required List<EventModel> events,
    required List<String> interests,
    required DateTime now,
    Set<String> excludedEventIds = const {},
    Map<String, String> clubCategoryById = const {},
    String personalizationSeed = '',
  }) {
    final normalizedInterests = InterestCatalog.normalizedInterestSet(
      interests,
    );
    final interestKeywords = InterestCatalog.keywordsForInterests(interests);
    final nowUtc = now.toUtc();

    final scored = [
      for (final event in events)
        if (!excludedEventIds.contains(event.id))
          () {
            final eventScore = _eventScore(
              event: event,
              nowUtc: nowUtc,
              normalizedInterests: normalizedInterests,
              interestKeywords: interestKeywords,
              hostingClubCategory: event.clubId == null
                  ? null
                  : clubCategoryById[event.clubId!],
            );
            return (
              event: event,
              score:
                  eventScore.score +
                  _personalizationBoost(
                    seed: personalizationSeed,
                    itemId: event.id,
                    maxScore: eventScore.hasInterestSignal ? 4.0 : 16.0,
                  ),
            );
          }(),
    ];

    scored.sort((a, b) {
      final scoreCmp = b.score.compareTo(a.score);
      if (scoreCmp != 0) return scoreCmp;

      final timeCmp = a.event.effectiveStartTime.compareTo(
        b.event.effectiveStartTime,
      );
      if (timeCmp != 0) return timeCmp;

      final attendeeCmp = b.event.registeredCount.compareTo(
        a.event.registeredCount,
      );
      if (attendeeCmp != 0) return attendeeCmp;

      return a.event.title.toLowerCase().compareTo(b.event.title.toLowerCase());
    });

    return scored.map((entry) => entry.event).toList();
  }

  static ({double score, bool hasInterestSignal}) _clubScore({
    required ClubModel club,
    required Set<String> normalizedInterests,
    required Set<String> interestKeywords,
  }) {
    final haystack = _clubHaystack(club);
    final keywordMatches = _keywordMatches(haystack, interestKeywords);
    final categoryMatchesInterest = _interestMatchesCategory(
      normalizedInterests: normalizedInterests,
      category: club.category,
    );

    final hasInterestSignal = keywordMatches > 0 || categoryMatchesInterest;
    final affinityBoost = hasInterestSignal ? 24.0 : 0.0;
    final interestScore = keywordMatches * 12.0;
    final categoryBonus = categoryMatchesInterest ? 18.0 : 0.0;
    final popularityScore = _ratioScore(
      value: club.memberCount,
      cap: 300,
      maxScore: 10.0,
    );

    return (
      score: affinityBoost + interestScore + categoryBonus + popularityScore,
      hasInterestSignal: hasInterestSignal,
    );
  }

  static ({double score, bool hasInterestSignal}) _eventScore({
    required EventModel event,
    required DateTime nowUtc,
    required Set<String> normalizedInterests,
    required Set<String> interestKeywords,
    required String? hostingClubCategory,
  }) {
    final haystack = _eventHaystack(
      event,
      hostingClubCategory: hostingClubCategory,
    );
    final keywordMatches = _keywordMatches(haystack, interestKeywords);
    final categorySignal = _categorySignal(
      normalizedInterests: normalizedInterests,
      eventCategory: event.categoryName,
      clubCategory: hostingClubCategory,
    );

    final startsInMinutes = event.effectiveStartTime
        .toUtc()
        .difference(nowUtc)
        .inMinutes;
    final freshnessScore = _eventFreshnessScore(startsInMinutes);
    final popularityScore = _ratioScore(
      value: event.registeredCount,
      cap: event.capacity <= 0 ? 100 : event.capacity,
      maxScore: 4.0,
    );

    final volunteeringInterest = normalizedInterests.contains(
      InterestCatalog.normalize('Volunteering'),
    );
    final volunteerBonus =
        volunteeringInterest && event.eventType == EventType.volunteer
        ? 8.0
        : 0.0;

    final hasInterestSignal =
        keywordMatches > 0 || categorySignal > 0 || volunteerBonus > 0;
    final affinityBoost = hasInterestSignal ? 30.0 : 0.0;

    return (
      score:
          affinityBoost +
          (keywordMatches * 14.0) +
          categorySignal +
          freshnessScore +
          popularityScore +
          volunteerBonus,
      hasInterestSignal: hasInterestSignal,
    );
  }

  static String _clubHaystack(ClubModel club) {
    return '${club.name} ${club.description} ${club.category}'.toLowerCase();
  }

  static String _eventHaystack(
    EventModel event, {
    String? hostingClubCategory,
  }) {
    return [
      event.title,
      event.description,
      event.categoryName ?? '',
      event.clubName ?? '',
      hostingClubCategory ?? '',
      event.eventType.displayLabel,
    ].join(' ').toLowerCase();
  }

  static double _eventFreshnessScore(int startsInMinutes) {
    if (startsInMinutes <= 0) return 10.0; // ongoing
    if (startsInMinutes <= 24 * 60) return 9.0;
    if (startsInMinutes <= 72 * 60) return 7.0;
    if (startsInMinutes <= 7 * 24 * 60) return 5.0;
    if (startsInMinutes <= 14 * 24 * 60) return 3.0;
    return 1.0;
  }

  static double _ratioScore({
    required int value,
    required int cap,
    required double maxScore,
  }) {
    if (cap <= 0) return 0;
    final ratio = value / cap;
    return ratio.clamp(0, 1) * maxScore;
  }

  static bool _interestMatchesCategory({
    required Set<String> normalizedInterests,
    required String category,
  }) {
    if (normalizedInterests.isEmpty) return false;
    final categoryTokens = _tokenize(category.toLowerCase());

    for (final interest in normalizedInterests) {
      final interestTokens = _tokenize(interest);
      for (final token in interestTokens) {
        if (token.length >= 3 && categoryTokens.contains(token)) return true;
      }
    }

    return false;
  }

  static int _keywordMatches(String haystack, Set<String> keywords) {
    if (keywords.isEmpty) return 0;

    final tokens = _tokenize(haystack);
    var matches = 0;

    for (final keyword in keywords) {
      final normalized = keyword.trim().toLowerCase();
      if (normalized.isEmpty) continue;

      final isPhrase = normalized.contains(' ') || normalized.contains('-');
      if (isPhrase) {
        if (haystack.contains(normalized)) matches++;
      } else if (tokens.contains(normalized)) {
        matches++;
      }
    }

    return matches;
  }

  static double _categorySignal({
    required Set<String> normalizedInterests,
    required String? eventCategory,
    required String? clubCategory,
  }) {
    var score = 0.0;

    if (eventCategory != null &&
        _interestMatchesCategory(
          normalizedInterests: normalizedInterests,
          category: eventCategory,
        )) {
      score += 16.0;
    }

    if (clubCategory != null &&
        _interestMatchesCategory(
          normalizedInterests: normalizedInterests,
          category: clubCategory,
        )) {
      score += 10.0;
    }

    return score;
  }

  static double _personalizationBoost({
    required String seed,
    required String itemId,
    required double maxScore,
  }) {
    if (seed.trim().isEmpty || maxScore <= 0) return 0.0;
    final hash = _stableHash('$seed|$itemId');
    final bucket = hash % 97; // deterministic spread
    final normalized = bucket / 96;
    return normalized * maxScore;
  }

  static int _stableHash(String input) {
    var hash = 2166136261;
    for (final code in input.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  static Set<String> _tokenize(String text) {
    return RegExp(
      r'[a-z0-9]+',
    ).allMatches(text).map((match) => match.group(0)!).toSet();
  }
}
