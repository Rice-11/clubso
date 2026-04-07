/// Gemini AI configuration for the CLUBSO AI Assistant.
///
/// ⚠️  Do NOT commit a real API key to a public repository.
///     Add ai_config.dart to .gitignore for production projects.
library;

abstract final class AiConfig {
  /// Google Gemini API key.
  static const String apiKey = 'AIzaSyCGeRge9XcD7PW6uFUMmDlIReEDSsrO6_8';

  /// Gemini 3.1 Flash Lite Preview — fast, multimodal, target < 3s (AI7).
  static const String model = 'gemini-3.1-flash-lite-preview';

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
