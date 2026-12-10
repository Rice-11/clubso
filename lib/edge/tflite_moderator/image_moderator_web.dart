/// Web placeholder for image moderation because TFLite cannot run in browsers.
library;

import 'dart:io';

import 'moderation_result.dart';

/// Always flags images with a warning on web since on-device scanning is unavailable.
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
