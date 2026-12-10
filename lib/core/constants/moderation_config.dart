/// Content moderation configuration.
library;

abstract final class ModerationConfig {
  /// Timeout per moderation call — generous to avoid false blocks on slow networks.
  static const Duration timeout = Duration(seconds: 10);
}
