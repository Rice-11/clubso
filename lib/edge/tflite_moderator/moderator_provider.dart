/// Riverpod Provider for Content Moderator lifecycle.
///
/// Manages TFLite interpreter lifecycle so the model is loaded
/// once and stays in memory for the app's lifetime.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_moderator.dart';

/// State of the moderator initialization.
class ModeratorState {
  const ModeratorState({
    required this.isInitialized,
    required this.isModelAvailable,
    this.error,
  });

  /// Initial state before any initialization.
  const ModeratorState.initial()
    : isInitialized = false,
      isModelAvailable = false,
      error = null;

  /// Whether initialization has been attempted.
  final bool isInitialized;

  /// Whether the TFLite model loaded successfully.
  final bool isModelAvailable;

  /// Error message if initialization failed.
  final String? error;
}

/// Notifier that manages moderator lifecycle.
class ModeratorNotifier extends Notifier<ModeratorState> {
  @override
  ModeratorState build() {
    // Auto-dispose: clean up on provider disposal
    ref.onDispose(() {
      ImageModerator.dispose();
    });

    return const ModeratorState.initial();
  }

  /// Initialize the TFLite model.
  ///
  /// Safe to call multiple times — only loads once.
  Future<void> initialize() async {
    if (state.isInitialized) return;

    try {
      final success = await ImageModerator.initialize();
      state = ModeratorState(isInitialized: true, isModelAvailable: success);
    } catch (e) {
      state = ModeratorState(
        isInitialized: true,
        isModelAvailable: false,
        error: e.toString(),
      );
    }
  }
}

/// Provider for moderator state and lifecycle.
///
/// Usage in a widget:
/// ```dart
/// final moderatorState = ref.watch(moderatorProvider);
///
/// // Initialize on first use
/// ref.read(moderatorProvider.notifier).initialize();
/// ```
final moderatorProvider = NotifierProvider<ModeratorNotifier, ModeratorState>(
  ModeratorNotifier.new,
);
