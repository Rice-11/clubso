/// Image Content Moderator Engine — Native (TFLite).
///
/// This file is ONLY imported on native platforms (Android, iOS,
/// Windows, Linux, macOS) where dart:ffi is available.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'moderation_result.dart';

/// Native image moderation engine using TFLite.
class ImageModeratorPlatform {
  ImageModeratorPlatform._();

  // ──────────────────────────────────────────────────────────────
  // Configuration
  // ──────────────────────────────────────────────────────────────

  static const String modelAssetPath =
      'assets/ml_models/content_moderator.tflite';
  static const int inputSize = 224;

  /// Probability threshold above which an image is considered unsafe.
  static const double unsafeThreshold = 0.6;

  // ──────────────────────────────────────────────────────────────
  // Interpreter State
  // ──────────────────────────────────────────────────────────────

  static Interpreter? _interpreter;
  static bool _initAttempted = false;
  static bool _isReady = false;

  static bool get isReady => _isReady;

  // ──────────────────────────────────────────────────────────────
  // Lifecycle
  // ──────────────────────────────────────────────────────────────

  static Future<bool> initialize() async {
    if (_isReady) return true;
    if (_initAttempted) return false;

    _initAttempted = true;

    try {
      _interpreter = await Interpreter.fromAsset(modelAssetPath);
      _isReady = true;
      debugPrint('✅ TFLite content moderator model loaded.');
      return true;
    } catch (e) {
      debugPrint('⚠️ TFLite model not available: $e');
      debugPrint('   Image moderation will fail-open (approve all content).');
      _isReady = false;
      return false;
    }
  }

  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isReady = false;
    _initAttempted = false;
    debugPrint('🧹 TFLite interpreter disposed.');
  }

  // ──────────────────────────────────────────────────────────────
  // Inference
  // ──────────────────────────────────────────────────────────────

  /// Scans [imageFile] for inappropriate content.
  ///
  /// **Fail-open design**: if the model is unavailable, or any error occurs
  /// during inference, this returns [ModerationResult.approved] — content is
  /// never blocked due to a missing model or infrastructure failure.
  /// Only an explicit unsafe score ≥ [unsafeThreshold] causes a rejection.
  static Future<ModerationResult> scan(File imageFile) async {
    // Model not loaded — fail open so content is never blocked by infra issues.
    if (!_isReady || _interpreter == null) {
      debugPrint('ℹ️ Image moderation skipped (model unavailable) — approved.');
      return ModerationResult.approved(confidenceScore: 1.0);
    }

    if (!await imageFile.exists()) {
      debugPrint('ℹ️ Image file not found — approved (fail-open).');
      return ModerationResult.approved(confidenceScore: 1.0);
    }

    try {
      final imageBytes = await imageFile.readAsBytes();
      final input = _preprocess(imageBytes);

      if (input == null) {
        // Decode failed — fail open.
        debugPrint('ℹ️ Image decode failed — approved (fail-open).');
        return ModerationResult.approved(confidenceScore: 1.0);
      }

      // Binary classification output: [safe_prob, unsafe_prob]
      final output = List.filled(1 * 2, 0.0).reshape([1, 2]);
      _interpreter!.run(input, output);

      final safeScore = (output[0] as List<double>)[0];
      final unsafeScore = (output[0] as List<double>)[1];

      if (unsafeScore >= unsafeThreshold) {
        return ModerationResult.flagged(
          'Image may contain inappropriate content.',
          confidenceScore: unsafeScore,
        );
      }

      return ModerationResult.approved(confidenceScore: safeScore);
    } catch (e) {
      // Any inference error → fail open.
      debugPrint('⚠️ Image moderation inference error: $e — approved (fail-open).');
      return ModerationResult.approved(confidenceScore: 1.0);
    }
  }

  // ──────────────────────────────────────────────────────────────
  // Pre-processing
  // ──────────────────────────────────────────────────────────────

  /// Decodes [imageBytes] (JPEG/PNG/etc.) and resizes to [inputSize]×[inputSize],
  /// returning a normalised [0,1] float tensor shaped [1, H, W, 3].
  ///
  /// Returns null if the image cannot be decoded (caller should fail-open).
  static List<List<List<List<double>>>>? _preprocess(Uint8List imageBytes) {
    // Decode the compressed image (JPEG/PNG/etc.) to raw pixel data.
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) return null;

    // Resize to the model's expected input dimensions.
    final resized = img.copyResize(
      decoded,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );

    // Build [1, H, W, 3] float tensor normalised to [0, 1].
    final tensor = List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (row) => List.generate(
          inputSize,
          (col) {
            final pixel = resized.getPixel(col, row);
            return [
              pixel.r.toDouble() / 255.0,
              pixel.g.toDouble() / 255.0,
              pixel.b.toDouble() / 255.0,
            ];
          },
        ),
      ),
    );

    return tensor;
  }
}
