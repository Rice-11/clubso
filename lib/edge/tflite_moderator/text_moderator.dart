/// Offline text filter that catches banned words, leet-speak, and spaced-out letters.
library;

import 'moderation_result.dart';

class TextModerator {
  const TextModerator._();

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

  /// Checks whole words first (after decoding leet-speak), then checks spaced-out letters like "f.u.c.k".
  static bool containsRestricted(String input) {
    if (input.trim().isEmpty) return false;

    final normalised = _normalise(input);

    for (final keyword in _restrictedKeywords) {
      if (keyword.contains(' ')) {
        if (normalised.contains(keyword)) return true;
      } else {
        // Match whole words only so "class" does not trigger "ass".
        final pattern = RegExp(
          r'(?<![a-z])' + RegExp.escape(keyword) + r'(?![a-z])',
          caseSensitive: false,
        );
        if (pattern.hasMatch(normalised)) return true;
      }
    }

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

  static String _normalise(String input) {
    var result = input.toLowerCase();

    _charSubstitutions.forEach((key, value) {
      result = result.replaceAll(key, value);
    });

    // Collapse extra spaces while keeping single word breaks intact.
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();

    return result;
  }

  /// Joins separated single letters like "f.u.c.k" without squishing normal words together.
  static String _collapseSeparators(String input) {
    return input.replaceAll(
      RegExp(r'(?<=[a-z])(?<=(?:^|[^a-z])[a-z])[.\-_\s]+(?=[a-z](?:[^a-z]|$))'),
      '',
    );
  }
}
