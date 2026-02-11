/// Image Content Moderator Engine — Native (TFLite).
///
/// This file is ONLY imported on native platforms (Android, iOS,
/// Windows, Linux, macOS) where dart:ffi is available.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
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
  static const int inputWidth = 224;
  static const int inputHeight = 224;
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
      debugPrint('   Image moderation will return cautionary results.');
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

  static Future<ModerationResult> scan(File imageFile) async {
    if (!_isReady || _interpreter == null) {
      return ModerationResult.flagged(
        'Image moderation model not available. Content held for manual review.',
        confidenceScore: 0.0,
      );
    }

    if (!await imageFile.exists()) {
      return ModerationResult.flagged(
        'Image file not found.',
        confidenceScore: 0.0,
      );
    }

    try {
      final imageBytes = await imageFile.readAsBytes();
      final input = _preprocess(imageBytes);

      // Binary classification output: [safe, unsafe]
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
      debugPrint('❌ Image moderation inference error: $e');
      return ModerationResult.flagged(
        'Image moderation failed. Content held for manual review.',
        confidenceScore: 0.0,
      );
    }
  }

  // ──────────────────────────────────────────────────────────────
  // Pre-processing
  // ──────────────────────────────────────────────────────────────

  static List<List<List<List<double>>>> _preprocess(Uint8List imageBytes) {
    final input = List.generate(
      1,
      (_) => List.generate(
        inputHeight,
        (_) => List.generate(inputWidth, (_) => List.filled(3, 0.0)),
      ),
    );

    final pixelCount = inputWidth * inputHeight;
    for (var i = 0; i < pixelCount && (i * 3 + 2) < imageBytes.length; i++) {
      final row = i ~/ inputWidth;
      final col = i % inputWidth;
      input[0][row][col][0] = imageBytes[i * 3] / 255.0;
      input[0][row][col][1] = imageBytes[i * 3 + 1] / 255.0;
      input[0][row][col][2] = imageBytes[i * 3 + 2] / 255.0;
    }

    return input;
  }
}
