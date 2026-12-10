/// Picks the native TFLite image checker on devices or the fallback stub on web.
library;

import 'dart:io';

import 'moderation_result.dart';

// Load the web stub unless native FFI is available.
import 'image_moderator_web.dart'
    if (dart.library.ffi) 'image_moderator_native.dart';

class ImageModerator {
  ImageModerator._();

  static bool get isReady => ImageModeratorPlatform.isReady;

  static Future<bool> initialize() => ImageModeratorPlatform.initialize();

  static void dispose() => ImageModeratorPlatform.dispose();

  static Future<ModerationResult> scan(File imageFile) =>
      ImageModeratorPlatform.scan(imageFile);
}
