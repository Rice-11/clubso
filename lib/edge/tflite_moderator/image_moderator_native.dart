/// On-device image safety checker using TFLite (mobile and desktop only).
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'moderation_result.dart';

class ImageModeratorPlatform {
  ImageModeratorPlatform._();

  static const String modelAssetPath =
      'assets/ml_models/content_moderator.tflite';
  static const int inputSize = 224;
  static const double unsafeThreshold = 0.6;

  static Interpreter? _interpreter;
  static bool _initAttempted = false;
  static bool _isReady = false;

  static bool get isReady => _isReady;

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

  /// Checks an image on-device and lets it pass if the model is missing or fails, so app errors never block users.
  static Future<ModerationResult> scan(File imageFile) async {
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
        debugPrint('ℹ️ Image decode failed — approved (fail-open).');
        return ModerationResult.approved(confidenceScore: 1.0);
      }

      // Model outputs two probabilities: [safe, unsafe].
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
      debugPrint('⚠️ Image moderation inference error: $e — approved (fail-open).');
      return ModerationResult.approved(confidenceScore: 1.0);
    }
  }

  /// Resizes the image to 224x224 and scales pixel colors to 0.0-1.0 for the model.
  static List<List<List<List<double>>>>? _preprocess(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) return null;

    final resized = img.copyResize(
      decoded,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.linear,
    );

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
