abstract final class ModerationConfig {
  /// Wait up to 10 seconds so slow networks do not falsely block posts.
  static const Duration timeout = Duration(seconds: 10);
}
