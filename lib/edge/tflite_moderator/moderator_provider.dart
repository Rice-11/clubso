/// Keeps the image moderation model loaded for the lifetime of the app.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_moderator.dart';

class ModeratorState {
  const ModeratorState({
    required this.isInitialized,
    required this.isModelAvailable,
    this.error,
  });

  const ModeratorState.initial()
    : isInitialized = false,
      isModelAvailable = false,
      error = null;

  final bool isInitialized;
  final bool isModelAvailable;
  final String? error;
}

class ModeratorNotifier extends Notifier<ModeratorState> {
  @override
  ModeratorState build() {
    ref.onDispose(() {
      ImageModerator.dispose();
    });

    return const ModeratorState.initial();
  }

  /// Safe to call multiple times; the model only loads once.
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

final moderatorProvider = NotifierProvider<ModeratorNotifier, ModeratorState>(
  ModeratorNotifier.new,
);
