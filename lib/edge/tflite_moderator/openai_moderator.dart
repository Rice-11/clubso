/// OpenAI Moderation API client.
///
/// Context-aware text moderation that understands natural language.
/// Correctly handles idioms like "my legs are killing me" (not flagged)
/// while catching genuine threats, hate speech, and harassment.
///
/// Fails gracefully — API errors return approved so users are never
/// blocked by network issues or API downtime.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/moderation_config.dart';
import 'moderation_result.dart';

/// Calls the OpenAI Moderation API for context-aware text checking.
class OpenAiModerator {
  const OpenAiModerator._();

  /// Custom per-category thresholds — intentionally lower than OpenAI's
  /// defaults to catch veiled/indirect harmful content.
  ///
  /// OpenAI's default threshold is ~0.5. Indirect phrasing like
  /// "I would suggest you ending your existence" scores ~0.2–0.3 on
  /// self-harm categories — well below the default but clearly harmful.
  /// A university community warrants stricter settings than a public forum.
  static const Map<String, double> _customThresholds = {
    // Self-harm: any hint must be blocked — indirect suicide encouragement
    // ("ending your existence", "not be here anymore") scores low but is serious.
    'self-harm': 0.05,
    'self-harm/instructions': 0.05,
    'self-harm/intent': 0.05,
    // Threatening harassment: direct threats to a person
    'harassment/threatening': 0.10,
    'violence/graphic': 0.15,
    'violence': 0.20,
  };

  /// Check [input] text against OpenAI's content policy.
  ///
  /// Two-layer decision:
  /// 1. OpenAI's default `flagged` boolean — catches clear violations.
  /// 2. Custom lower thresholds on `category_scores` — catches subtle/veiled
  ///    harmful content that scores below OpenAI's conservative defaults.
  ///
  /// Fails gracefully — API errors return approved so users are never
  /// blocked by network issues or API downtime.
  static Future<ModerationResult> check(String input) async {
    if (ModerationConfig.openAiApiKey.isEmpty) {
      debugPrint('[Moderation] OpenAI API key not configured (fail-open)');
      return ModerationResult.approved(confidenceScore: 0.5);
    }

    try {
      final response = await http
          .post(
            Uri.parse(ModerationConfig.endpoint),
            headers: {
              'Authorization': 'Bearer ${ModerationConfig.openAiApiKey}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'input': input}),
          )
          .timeout(ModerationConfig.timeout);

      debugPrint('[Moderation] API status: ${response.statusCode}');

      if (response.statusCode != 200) {
        debugPrint('[Moderation] API error body: ${response.body}');
        return ModerationResult.approved(confidenceScore: 0.5);
      }

      debugPrint('[Moderation] API response: ${response.body}');

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final results = body['results'] as List?;
      if (results == null || results.isEmpty) {
        return ModerationResult.approved(confidenceScore: 0.5);
      }

      final result = results.first as Map<String, dynamic>;
      final flaggedByDefault = result['flagged'] as bool? ?? false;

      // Layer 2: check raw category scores against custom thresholds.
      final scores = result['category_scores'] as Map<String, dynamic>? ?? {};

      debugPrint('[Moderation] Scores: $scores');

      String? customTriggered;
      for (final entry in _customThresholds.entries) {
        final score = (scores[entry.key] as num?)?.toDouble() ?? 0.0;
        if (score >= entry.value) {
          customTriggered = entry.key;
          debugPrint(
            '[Moderation] Custom threshold hit: ${entry.key} = $score (threshold: ${entry.value})',
          );
          break;
        }
      }

      if (!flaggedByDefault && customTriggered == null) {
        debugPrint('[Moderation] APPROVED — all scores below thresholds');
        return ModerationResult.approved(confidenceScore: 1.0);
      }

      // Collect all triggered category names for the result reason.
      final categories = result['categories'] as Map<String, dynamic>? ?? {};
      final triggered = [
        ...categories.entries
            .where((e) => e.value == true)
            .map((e) => e.key.replaceAll('/', ' ')),
        if (customTriggered != null && categories[customTriggered] != true)
          customTriggered.replaceAll('/', ' '),
      ];

      debugPrint('[Moderation] FLAGGED: $triggered');

      return ModerationResult.flagged(
        triggered.isNotEmpty ? triggered.join(', ') : 'policy violation',
        confidenceScore: 0.0,
      );
    } catch (e, st) {
      // Network error, timeout, parse failure — fail open
      debugPrint('[Moderation] EXCEPTION: $e\n$st');
      return ModerationResult.approved(confidenceScore: 0.5);
    }
  }
}
