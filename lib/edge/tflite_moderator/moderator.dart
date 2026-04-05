/// Content Moderator Facade.
///
/// The ONLY class teammates need to use for content moderation.
/// Hides all complexity behind simple static methods.
///
/// ## Usage
///
/// ```dart
/// // Text check — one line
/// if (await Moderator.containsRestrictedText(userInput)) {
///   showError('Content contains restricted language.');
///   return;
/// }
///
/// // Image check — one line
/// final result = await Moderator.scanImage(selectedPhoto);
/// if (!result.isApproved) {
///   showError('Image flagged: ${result.reason}');
///   return;
/// }
/// ```
library;

import 'dart:io';

import 'gemini_image_moderator.dart';
import 'gemini_moderator.dart';
import 'image_moderator.dart';
import 'moderation_result.dart';
import 'text_moderator.dart';

/// Plug-and-play content moderation API.
///
/// Provides dead-simple methods for checking user-generated content.
/// All heavy lifting (TFLite, regex, normalisation) is handled internally.
class Moderator {
  // Private constructor — this is a utility class
  const Moderator._();

  // ──────────────────────────────────────────────────────────────
  // Text Moderation
  // ──────────────────────────────────────────────────────────────

  /// Check if text contains restricted content (profanity, slurs, threats).
  ///
  /// Returns `true` if restricted content is found.
  ///
  /// ```dart
  /// if (await Moderator.containsRestrictedText(postText)) {
  ///   // Block the post
  /// }
  /// ```
  static Future<bool> containsRestrictedText(String input) async {
    return TextModerator.containsRestricted(input);
  }

  /// Check text and get a detailed moderation result.
  ///
  /// Returns [ModerationResult] with approval status and reason.
  static Future<ModerationResult> checkText(String input) async {
    return TextModerator.checkText(input);
  }

  /// Full content moderation for user-generated public text.
  ///
  /// Two-pass strategy:
  /// 1. Fast regex check (offline) — catches slurs and explicit phrases.
  /// 2. OpenAI Moderation API — context-aware, handles nuanced language.
  ///    Correctly passes idioms like "my legs are killing me".
  ///
  /// Fails gracefully — if the OpenAI API is unavailable, falls back to
  /// regex-only and does not block the user.
  ///
  /// Use this for all user-submitted content that is visible to others:
  /// posts, comments, bios, event descriptions, application reasons.
  static Future<ModerationResult> moderateText(String input) async {
    if (input.trim().isEmpty) return ModerationResult.approved();

    // Pass 1: fast offline regex
    final regexResult = TextModerator.checkText(input);
    if (!regexResult.isApproved) return regexResult;

    // Pass 2: context-aware Gemini check
    return GeminiModerator.check(input);
  }

  // ──────────────────────────────────────────────────────────────
  // Image Moderation
  // ──────────────────────────────────────────────────────────────

  /// Scan an image file for inappropriate content.
  ///
  /// Loads the TFLite model, pre-processes the image, and runs inference.
  /// Returns [ModerationResult] with `isApproved` and `confidenceScore`.
  ///
  /// **Graceful failure**: If the TFLite model is not available,
  /// returns a cautionary result instead of crashing.
  ///
  /// ```dart
  /// final result = await Moderator.scanImage(imageFile);
  /// if (!result.isApproved) {
  ///   showWarning(result.reason);
  /// }
  /// ```
  static Future<ModerationResult> scanImage(File imageFile) async {
    // Try on-device TFLite first (free, no network).
    await ImageModerator.initialize();
    if (ImageModerator.isReady) {
      return ImageModerator.scan(imageFile);
    }
    // TFLite model unavailable — fall back to Gemini Vision.
    return GeminiImageModerator.scan(imageFile);
  }

  // ──────────────────────────────────────────────────────────────
  // Lifecycle
  // ──────────────────────────────────────────────────────────────

  /// Initialize the moderator (pre-load TFLite model).
  ///
  /// Optional — calling [scanImage] will auto-initialize.
  /// Use this for eager loading during app startup.
  static Future<void> initialize() async {
    await ImageModerator.initialize();
  }

  /// Release all moderator resources.
  static void dispose() {
    ImageModerator.dispose();
  }
}
