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
    // Ensure model is loaded (no-op if already loaded)
    await ImageModerator.initialize();
    return ImageModerator.scan(imageFile);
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
