/// OpenAI Moderation API configuration.
///
/// ⚠️  Do NOT commit a real API key to a public repository.
///     Add this file to .gitignore for production projects.
library;

abstract final class ModerationConfig {
  /// OpenAI API key for the Moderation endpoint.
  static const String openAiApiKey =
      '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';

  /// OpenAI Moderation endpoint (omni-moderation-latest model).
  static const String endpoint = 'https://api.openai.com/v1/moderations';

  /// Timeout per moderation call — generous to avoid false blocks on slow networks.
  static const Duration timeout = Duration(seconds: 10);
}
