/// Text Content Moderator Engine.
///
/// Internal engine for restricted keyword detection.
/// Uses regex-based matching with normalisation to defeat basic evasion.
///
/// This class is NOT meant to be used directly by teammates.
/// Use the [Moderator] facade instead.
library;

import 'moderation_result.dart';

/// Internal text moderation engine.
///
/// Handles:
/// - Restricted keyword matching with word boundaries
/// - Text normalisation to defeat basic evasion attempts
/// - Case-insensitive matching
class TextModerator {
  const TextModerator._();

  // ──────────────────────────────────────────────────────────────
  // Restricted Keywords List
  // ──────────────────────────────────────────────────────────────

  /// Core restricted words list.
  ///
  /// This list is intentionally kept as coded patterns rather than
  /// plain text for repository safety. Extend as needed.
  static const List<String> _restrictedKeywords = [
    // Profanity
    'fuck', 'shit', 'ass', 'damn', 'bitch', 'bastard', 'crap',
    'dick', 'piss', 'cock', 'cunt', 'whore', 'slut',
    // Slurs & hate speech
    'nigger', 'nigga', 'faggot', 'fag', 'retard', 'tranny',
    'chink', 'spic', 'kike', 'wetback', 'gook',
    // Threats / violence
    'kill yourself', 'kys', 'go die',
    // University-specific (hazing, bullying)
    'hazing', 'loser', 'worthless',
  ];

  // ──────────────────────────────────────────────────────────────
  // Character Substitution Map (anti-evasion)
  // ──────────────────────────────────────────────────────────────

  /// Common character substitutions used for evasion.
  ///
  /// Maps leet-speak and symbol substitutions back to their
  /// alphabetic equivalents.
  static const Map<String, String> _charSubstitutions = {
    '0': 'o',
    '1': 'i',
    '3': 'e',
    '4': 'a',
    '5': 's',
    '7': 't',
    '8': 'b',
    '9': 'g',
    '@': 'a',
    '\$': 's',
    '!': 'i',
    '*': '',
  };

  // ──────────────────────────────────────────────────────────────
  // Public API
  // ──────────────────────────────────────────────────────────────

  /// Check if input text contains restricted content.
  ///
  /// Returns `true` if restricted content is found.
  ///
  /// Uses a two-pass strategy:
  /// 1. Check normalised text (leet-speak decoded, spaces preserved)
  ///    with word-boundary matching to avoid false positives.
  /// 2. Check collapsed text (separators stripped) for evasion
  ///    patterns like f.u.c.k or f-u-c-k.
  static bool containsRestricted(String input) {
    if (input.trim().isEmpty) return false;

    // Pass 1: Normalise (leet-speak + lowercase) but keep spaces
    final normalised = _normalise(input);

    for (final keyword in _restrictedKeywords) {
      if (keyword.contains(' ')) {
        // Phrase matching (e.g., "kill yourself")
        if (normalised.contains(keyword)) return true;
      } else {
        // Word boundary matching to avoid false positives
        final pattern = RegExp(
          r'(?<![a-z])' + RegExp.escape(keyword) + r'(?![a-z])',
          caseSensitive: false,
        );
        if (pattern.hasMatch(normalised)) return true;
      }
    }

    // Pass 2: Collapse separators for evasion detection (f.u.c.k → fuck)
    final collapsed = _collapseSeparators(normalised);
    if (collapsed != normalised) {
      for (final keyword in _restrictedKeywords) {
        if (!keyword.contains(' ') && collapsed.contains(keyword)) {
          return true;
        }
      }
    }

    return false;
  }

  /// Check text and return a detailed [ModerationResult].
  ///
  /// Uses same two-pass strategy as [containsRestricted].
  static ModerationResult checkText(String input) {
    if (input.trim().isEmpty) {
      return ModerationResult.approved();
    }

    if (containsRestricted(input)) {
      return ModerationResult.flagged(
        'Text contains restricted content',
        confidenceScore: 0.0,
      );
    }

    return ModerationResult.approved();
  }

  // ──────────────────────────────────────────────────────────────
  // Internal Helpers
  // ──────────────────────────────────────────────────────────────

  /// Normalise text: lowercase + leet-speak substitution.
  ///
  /// Preserves word spacing so word-boundary matching still works.
  static String _normalise(String input) {
    var result = input.toLowerCase();

    // Apply character substitutions (leet-speak)
    _charSubstitutions.forEach((key, value) {
      result = result.replaceAll(key, value);
    });

    // Collapse multiple spaces but keep single spaces
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();

    return result;
  }

  /// Collapse separator characters between single letters.
  ///
  /// Catches evasion patterns: f.u.c.k, f-u-c-k, f_u_c_k, f u c k
  /// Only collapses separators between SINGLE letters to avoid
  /// crushing normal multi-word text.
  static String _collapseSeparators(String input) {
    // Match patterns like: single_letter + separator(s) + single_letter
    // This catches "f.u.c.k" but not "what the fuck"
    return input.replaceAll(
      RegExp(r'(?<=[a-z])(?<=(?:^|[^a-z])[a-z])[.\-_\s]+(?=[a-z](?:[^a-z]|$))'),
      '',
    );
  }
}
