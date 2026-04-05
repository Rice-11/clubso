/// Gemini-based content moderation for user-generated text.
///
/// Uses the existing Gemini AI key (AiConfig) with a structured safety
/// prompt tuned for a university club platform — catching subtle harmful
/// content like indirect suicide encouragement while avoiding false
/// positives on normal student speech.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/ai_config.dart';
import '../../core/constants/moderation_config.dart';
import 'moderation_result.dart';

class GeminiModerator {
  const GeminiModerator._();

  static Future<ModerationResult> check(String input) async {
    try {
      final escaped = input.replaceAll('\\', '\\\\').replaceAll('"', '\\"');

      final prompt =
          '''
You are a content safety filter for a university student club platform.

Analyse the text and respond with ONLY valid JSON — no markdown, no extra text.

BLOCK if the text contains ANY of:
- Encouragement of self-harm or suicide, whether direct OR indirect
  (e.g. "end your existence", "you should disappear", "the world is better without you",
  "I would suggest you ending your existence", "nobody would miss you")
- Threats of physical violence directed at a person
- Hate speech or slurs targeting race, religion, gender, or sexuality
- Explicit sexual content
- Targeted harassment or sustained personal attacks on a named individual
- Explicit profanity or vulgarity used in content that will be publicly visible
  (e.g. "fucking", "f***", "bullshit" used in sentences — this is a formal university platform)

DO NOT BLOCK:
- General frustration without profanity ("I hate this assignment", "this is annoying")
- Harmless hyperbole ("my legs are killing me", "I'm dying of laughter")
- Criticism of a club, event, or organisation (not targeting a specific person)
- Negative opinions that contain no profanity, threats, or slurs

Text to analyse: "$escaped"

Respond ONLY with one of these two JSON objects:
{"flagged": true, "reason": "brief reason"}
{"flagged": false, "reason": null}''';

      final url = Uri.parse(
        '${AiConfig.apiBaseUrl}${AiConfig.model}:generateContent'
        '?key=${AiConfig.apiKey}',
      );

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
              'generationConfig': {'maxOutputTokens': 60, 'temperature': 0.0},
            }),
          )
          .timeout(ModerationConfig.timeout);

      if (response.statusCode != 200) {
        debugPrint(
          '[Moderation] Gemini error ${response.statusCode}: ${response.body}',
        );
        return ModerationResult.approved(confidenceScore: 0.5);
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;

      // Safety block at prompt level → treat as flagged.
      final blockReason = (body['promptFeedback']
          as Map<String, dynamic>?)?['blockReason'] as String?;
      if (blockReason != null) {
        debugPrint('[Moderation] Text BLOCKED by Gemini safety: $blockReason');
        return ModerationResult.flagged(
          'Content was blocked by safety filters.',
          confidenceScore: 0.0,
        );
      }

      final candidates = body['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        debugPrint('[Moderation] Gemini: no candidates (fail-open)');
        return ModerationResult.approved(confidenceScore: 0.5);
      }

      // Candidate stopped for safety → flagged.
      final finishReason = candidates.first['finishReason'] as String?;
      if (finishReason == 'SAFETY') {
        debugPrint('[Moderation] Text FLAGGED by Gemini (finishReason: SAFETY)');
        return ModerationResult.flagged(
          'Content was blocked by safety filters.',
          confidenceScore: 0.0,
        );
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List?;
      final rawText = (parts?.first['text'] as String? ?? '').trim();

      debugPrint('[Moderation] Gemini raw: $rawText');

      // Strip markdown code fences if Gemini wraps output in ```json ... ```
      final cleaned = rawText
          .replaceAll(RegExp(r'```json\s*|```\s*'), '')
          .trim();

      final json = jsonDecode(cleaned) as Map<String, dynamic>;
      final flagged = json['flagged'] as bool? ?? false;
      final reason = json['reason'] as String?;

      if (flagged) {
        debugPrint('[Moderation] FLAGGED by Gemini: $reason');
        return ModerationResult.flagged(
          reason ?? 'policy violation',
          confidenceScore: 0.0,
        );
      }

      debugPrint('[Moderation] Approved by Gemini');
      return ModerationResult.approved(confidenceScore: 1.0);
    } catch (e, st) {
      debugPrint('[Moderation] Gemini exception: $e\n$st');
      return ModerationResult.approved(confidenceScore: 0.5);
    }
  }
}
