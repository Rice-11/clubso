/// Main entry point for checking user text and images before posting.
library;

import 'dart:io';

import 'gemini_image_moderator.dart';
import 'gemini_moderator.dart';
import 'image_moderator.dart';
import 'moderation_result.dart';
import 'text_moderator.dart';

class Moderator {
  const Moderator._();

  static Future<bool> containsRestrictedText(String input) async {
    return TextModerator.containsRestricted(input);
  }

  static Future<ModerationResult> checkText(String input) async {
    return TextModerator.checkText(input);
  }

  /// Checks public text in two steps: fast offline word matching first, then Gemini for context.
  /// Lets the text through if Gemini cannot be reached.
  static Future<ModerationResult> moderateText(String input) async {
    if (input.trim().isEmpty) return ModerationResult.approved();

    final regexResult = TextModerator.checkText(input);
    if (!regexResult.isApproved) return regexResult;

    return GeminiModerator.check(input);
  }

  /// Checks an image using the on-device TFLite model first, falling back to Gemini if unavailable.
  static Future<ModerationResult> scanImage(File imageFile) async {
    await ImageModerator.initialize();
    if (ImageModerator.isReady) {
      return ImageModerator.scan(imageFile);
    }
    return GeminiImageModerator.scan(imageFile);
  }

  static Future<void> initialize() async {
    await ImageModerator.initialize();
  }

  static void dispose() {
    ImageModerator.dispose();
  }
}
