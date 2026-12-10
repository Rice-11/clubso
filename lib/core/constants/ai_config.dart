/// Gemini AI settings. Never commit a real API key here.
library;

abstract final class AiConfig {
  /// Pass at build time with --dart-define=GEMINI_API_KEY=your_key.
  static const String apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static const String model = 'gemma-4-31b-it';

  /// Medium thinking budget for AI replies.
  static const int thinkingBudget = 2048;

  /// Base URL where the model name and API key get added at call time.
  static const String apiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/';

  static const int maxTokens = 2048;

  static const int maxMessagesPerSession = 50;

  /// Wait up to 30 seconds so slow AI replies do not time out.
  static const Duration requestTimeout = Duration(seconds: 30);
}
