/// Unit tests for the Edge AI Content Moderator.
///
/// Tests the TextModerator engine for:
/// - Direct keyword matching
/// - Evasion detection (leet-speak, separators)
/// - False positive prevention
/// - Edge cases (empty string, whitespace)
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:clubso/edge/tflite_moderator/text_moderator.dart';
import 'package:clubso/edge/tflite_moderator/moderation_result.dart';

void main() {
  group('TextModerator — Direct Keyword Matching', () {
    test('detects basic profanity', () {
      expect(TextModerator.containsRestricted('what the fuck'), isTrue);
      expect(TextModerator.containsRestricted('this is shit'), isTrue);
      expect(TextModerator.containsRestricted('you bitch'), isTrue);
    });

    test('detects slurs', () {
      expect(TextModerator.containsRestricted('you faggot'), isTrue);
      expect(TextModerator.containsRestricted('stupid retard'), isTrue);
    });

    test('detects threats', () {
      expect(TextModerator.containsRestricted('go kill yourself'), isTrue);
      expect(TextModerator.containsRestricted('just kys'), isTrue);
    });

    test('case insensitive matching', () {
      expect(TextModerator.containsRestricted('FUCK YOU'), isTrue);
      expect(TextModerator.containsRestricted('FuCk'), isTrue);
      expect(TextModerator.containsRestricted('SHIT'), isTrue);
    });
  });

  group('TextModerator — Anti-Evasion', () {
    test('detects dot-separated evasion', () {
      expect(TextModerator.containsRestricted('f.u.c.k'), isTrue);
      expect(TextModerator.containsRestricted('s.h.i.t'), isTrue);
    });

    test('detects dash-separated evasion', () {
      expect(TextModerator.containsRestricted('f-u-c-k'), isTrue);
    });

    test('detects underscore-separated evasion', () {
      expect(TextModerator.containsRestricted('f_u_c_k'), isTrue);
    });

    test('detects space-separated evasion', () {
      expect(TextModerator.containsRestricted('f u c k'), isTrue);
    });

    test('detects leet-speak substitutions', () {
      // f4ck → normalises to fack...
      // Note: leet-speak may not perfectly match all words but
      // should catch common patterns
      expect(TextModerator.containsRestricted('sh1t'), isTrue);
      expect(TextModerator.containsRestricted('b1tch'), isTrue);
    });
  });

  group('TextModerator — False Positive Prevention', () {
    test('does NOT flag "class" (contains "ass")', () {
      expect(
        TextModerator.containsRestricted('I have a class tomorrow'),
        isFalse,
      );
    });

    test('does NOT flag "assignment" (contains "ass")', () {
      expect(
        TextModerator.containsRestricted('Submit your assignment'),
        isFalse,
      );
    });

    test('does NOT flag "classic"', () {
      expect(
        TextModerator.containsRestricted('That movie is a classic'),
        isFalse,
      );
    });

    test('does NOT flag "assess"', () {
      expect(
        TextModerator.containsRestricted('We need to assess the situation'),
        isFalse,
      );
    });

    test('does NOT flag "passionate"', () {
      expect(
        TextModerator.containsRestricted('She is passionate about coding'),
        isFalse,
      );
    });

    test('does NOT flag "cockatoo"', () {
      expect(
        TextModerator.containsRestricted('I saw a cockatoo at the zoo'),
        isFalse,
      );
    });

    test('does NOT flag "scrap"', () {
      expect(TextModerator.containsRestricted('scrap the old plan'), isFalse);
    });
  });

  group('TextModerator — Edge Cases', () {
    test('empty string returns false', () {
      expect(TextModerator.containsRestricted(''), isFalse);
    });

    test('whitespace-only returns false', () {
      expect(TextModerator.containsRestricted('   '), isFalse);
    });

    test('clean text returns false', () {
      expect(
        TextModerator.containsRestricted('Hello, welcome to ClubSo!'),
        isFalse,
      );
    });

    test('long clean text returns false', () {
      expect(
        TextModerator.containsRestricted(
          'The university club fair is next Wednesday. '
          'All registered clubs must submit their event proposals '
          'by Friday. Please ensure all documents are in order.',
        ),
        isFalse,
      );
    });
  });

  group('TextModerator — checkText() returns ModerationResult', () {
    test('flagged text returns ModerationResult with reason', () {
      final result = TextModerator.checkText('what the fuck');
      expect(result.isApproved, isFalse);
      expect(result.reason, isNotNull);
      expect(result.confidenceScore, equals(0.0));
    });

    test('clean text returns approved ModerationResult', () {
      final result = TextModerator.checkText('Hello world');
      expect(result.isApproved, isTrue);
      expect(result.reason, isNull);
      expect(result.confidenceScore, equals(1.0));
    });

    test('empty text returns approved', () {
      final result = TextModerator.checkText('');
      expect(result.isApproved, isTrue);
    });
  });

  group('ModerationResult — Data Class', () {
    test('approved factory creates correct state', () {
      final result = ModerationResult.approved(confidenceScore: 0.95);
      expect(result.isApproved, isTrue);
      expect(result.confidenceScore, equals(0.95));
      expect(result.reason, isNull);
    });

    test('flagged factory creates correct state', () {
      final result = ModerationResult.flagged(
        'Contains profanity',
        confidenceScore: 0.1,
      );
      expect(result.isApproved, isFalse);
      expect(result.confidenceScore, equals(0.1));
      expect(result.reason, equals('Contains profanity'));
    });

    test('toString provides readable output', () {
      final result = ModerationResult.approved();
      expect(result.toString(), contains('approved: true'));
    });
  });
}
