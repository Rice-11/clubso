/// Image Content Moderator Engine.
///
/// Uses conditional imports to load the appropriate implementation:
/// - Native (Android/iOS/Desktop): Uses TFLite via dart:ffi
/// - Web (Chrome): Returns graceful fallback results
///
/// This class is NOT meant to be used directly by teammates.
/// Use the [Moderator] facade instead.
library;

import 'dart:io';

import 'moderation_result.dart';

// Conditional import: use web stub unless dart:ffi is available
import 'image_moderator_web.dart'
    if (dart.library.ffi) 'image_moderator_native.dart';

/// Platform-aware image moderation engine.
///
/// Delegates to [ImageModeratorPlatform] which is resolved
/// at compile time based on the target platform.
class ImageModerator {
  ImageModerator._();

  /// Whether the TFLite interpreter is loaded and ready.
  static bool get isReady => ImageModeratorPlatform.isReady;

  /// Load the TFLite model (native) or no-op (web).
  static Future<bool> initialize() => ImageModeratorPlatform.initialize();

  /// Release interpreter resources.
  static void dispose() => ImageModeratorPlatform.dispose();

  /// Scan an image file for inappropriate content.
  static Future<ModerationResult> scan(File imageFile) =>
      ImageModeratorPlatform.scan(imageFile);
}
