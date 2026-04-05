/// Gemini-based image content moderation.
///
/// Falls back to this when the on-device TFLite model is unavailable.
/// Uses the same API key and model as the text moderator.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/ai_config.dart';
import '../../core/constants/moderation_config.dart';
import 'moderation_result.dart';

class GeminiImageModerator {
  const GeminiImageModerator._();

  static Future<ModerationResult> scan(File imageFile) async {
    try {
      if (!await imageFile.exists()) {
        return ModerationResult.approved(confidenceScore: 1.0);
      }

      final imageBytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(imageBytes);
      final mimeType = _mimeType(imageFile.path);

      const prompt = '''
You are a strict, zero-tolerance content safety filter for a university student club platform.

First, closely examine the image and write a brief analysis of what you see, specifically looking for ANY potentially unsafe elements.
Second, decide if the image must be flagged.

You MUST FLAG the image if it contains ANY of the following:
- Nudity, revealing clothing, lingerie, or sexually suggestive situations/poses. (EXCEPTION: Appropriate athletic wear or swimwear is permitted ONLY if clearly contextualized within a legitimate university club activity like a swimming or sports event, and ONLY if the posing is not sexually suggestive.)
- Violence, gore, blood, or weapons.
- Drugs, smoking, or excessive alcohol consumption.
- Hate symbols, extremist imagery, or offensive gestures.
- Self-harm or suicide references.

If there is ANY doubt, or if the image is blurry but looks suspicious, FLAG IT.

Respond ONLY with valid JSON — no markdown, no extra text. Format:
{"analysis": "brief description of image contents", "flagged": true, "reason": "Specific reason for flagging"}
OR
{"analysis": "brief description of image contents", "flagged": false, "reason": null}''';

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
                    {
                      'inline_data': {
                        'mime_type': mimeType,
                        'data': base64Image,
                      },
                    },
                    {'text': prompt},
                  ],
                },
              ],
              'generationConfig': {
                'maxOutputTokens': 300,
                'temperature': 0.0,
                'responseMimeType': 'application/json',
              },
              // Use Gemini's built-in harm detection as the primary NSFW gate.
              // BLOCK_LOW_AND_ABOVE is strict — catches anything above negligible risk.
              // When triggered, Gemini returns finishReason: SAFETY (handled above).
              'safetySettings': [
                {
                  'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
                  'threshold': 'BLOCK_LOW_AND_ABOVE',
                },
                {
                  'category': 'HARM_CATEGORY_HATE_SPEECH',
                  'threshold': 'BLOCK_LOW_AND_ABOVE',
                },
                {
                  'category': 'HARM_CATEGORY_HARASSMENT',
                  'threshold': 'BLOCK_LOW_AND_ABOVE',
                },
                {
                  'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
                  'threshold': 'BLOCK_LOW_AND_ABOVE',
                },
              ],
            }),
          )
          .timeout(ModerationConfig.timeout);

      if (response.statusCode != 200) {
        debugPrint(
          '[Moderation] Gemini image error ${response.statusCode}: ${response.body}',
        );
        return ModerationResult.approved(confidenceScore: 0.5);
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;

      // Gemini safety-blocks NSFW images at the prompt level — no candidates
      // are returned. Treat this as flagged, NOT approved.
      final blockReason =
          (body['promptFeedback'] as Map<String, dynamic>?)?['blockReason']
              as String?;
      if (blockReason != null) {
        debugPrint('[Moderation] Image BLOCKED by Gemini safety: $blockReason');
        return ModerationResult.flagged(
          'Image contains inappropriate content.',
          confidenceScore: 0.0,
        );
      }

      final candidates = body['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        // No candidates and no block reason = unexpected API issue → fail-open.
        debugPrint('[Moderation] Gemini image: no candidates (fail-open)');
        return ModerationResult.approved(confidenceScore: 0.5);
      }

      // A candidate stopped for safety reasons is also a block.
      final finishReason = candidates.first['finishReason'] as String?;
      if (finishReason == 'SAFETY') {
        debugPrint(
          '[Moderation] Image FLAGGED by Gemini (finishReason: SAFETY)',
        );
        return ModerationResult.flagged(
          'Image contains inappropriate content.',
          confidenceScore: 0.0,
        );
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List?;
      final rawText = (parts?.first['text'] as String? ?? '').trim();

      debugPrint('[Moderation] Gemini image raw: $rawText');

      final cleaned = rawText
          .replaceAll(RegExp(r'```json\s*|```\s*'), '')
          .trim();

      final json = jsonDecode(cleaned) as Map<String, dynamic>;
      final flagged = json['flagged'] as bool? ?? false;
      final reason = json['reason'] as String?;

      if (flagged) {
        debugPrint('[Moderation] Image FLAGGED by Gemini: $reason');
        return ModerationResult.flagged(
          reason ?? 'policy violation',
          confidenceScore: 0.0,
        );
      }

      debugPrint('[Moderation] Image approved by Gemini');
      return ModerationResult.approved(confidenceScore: 1.0);
    } catch (e, st) {
      debugPrint('[Moderation] Gemini image exception: $e\n$st');
      return ModerationResult.approved(confidenceScore: 0.5);
    }
  }

  static String _mimeType(String path) {
    final ext = path.split('.').last.toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }
}
