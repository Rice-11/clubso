/// Gemini AI configuration for the CLUBSO AI Assistant.
///
/// ⚠️  Do NOT commit a real API key to a public repository.
///     Add ai_config.dart to .gitignore for production projects.
library;

abstract final class AiConfig {
  /// Google Gemini API key.
  ///
  /// Provide via runtime define:
  /// flutter run --dart-define=GEMINI_API_KEY=your_key
  static const String apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  /// Gemma 4 31B instruction model.
  static const String model = 'gemma-4-31b-it';

  /// Thinking budget tuned to medium level.
  static const int thinkingBudget = 2048;

  /// Gemini generateContent endpoint (model + key appended at call time).
  static const String apiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/';

  /// Max output tokens per response.
  static const int maxTokens = 2048;

  /// Business rule AI6: max messages per session.
  static const int maxMessagesPerSession = 50;

  /// Timeout for each API call (increased to avoid timeout errors).
  static const Duration requestTimeout = Duration(seconds: 30);
}
