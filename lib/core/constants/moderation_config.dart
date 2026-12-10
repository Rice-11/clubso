/// OpenAI Moderation API configuration.
///
/// ⚠️  Do NOT commit a real API key to a public repository.
///     Add this file to .gitignore for production projects.
library;

abstract final class ModerationConfig {
  /// OpenAI API key for the Moderation endpoint.
  ///
  /// Provide via runtime define:
  /// flutter run --dart-define=OPENAI_API_KEY=your_key
  static const String openAiApiKey = String.fromEnvironment(
    'OPENAI_API_KEY',
    defaultValue: '',
  );

  /// OpenAI Moderation endpoint (omni-moderation-latest model).
  static const String endpoint = 'https://api.openai.com/v1/moderations';

  /// Timeout per moderation call — generous to avoid false blocks on slow networks.
  static const Duration timeout = Duration(seconds: 10);
}
