/// Image Moderator — Web Stub.
///
/// On web platforms, TFLite (dart:ffi) is not available.
/// This stub provides graceful fallback behavior.
library;

import 'dart:io';

import 'moderation_result.dart';

/// Web stub for image moderation.
///
/// Always returns a cautionary result since TFLite cannot
/// run in the browser. Text moderation works fully on web.
class ImageModeratorPlatform {
  ImageModeratorPlatform._();

  static bool get isReady => false;

  static Future<bool> initialize() async {
    return false;
  }

  static void dispose() {}

  static Future<ModerationResult> scan(File imageFile) async {
    return ModerationResult.flagged(
      'Image moderation is not available on web. '
      'Deploy to mobile/desktop for TFLite support.',
      confidenceScore: 0.0,
    );
  }
}
