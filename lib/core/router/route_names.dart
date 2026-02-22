/// Route name constants for CLUBSO.
///
/// Use these constants instead of hardcoded strings for navigation.
library;

/// Route name constants.
///
/// Usage:
/// ```dart
/// context.goNamed(RouteNames.home);
/// context.pushNamed(RouteNames.clubDetail, pathParameters: {'id': clubId});
/// ```
abstract final class RouteNames {
  // ============================================================
  // Authentication
  // ============================================================

  /// Login screen.
  static const String login = 'login';

  /// Registration flow.
  static const String register = 'register';

  /// Email OTP verification.
  static const String verifyOtp = 'verify-otp';

  /// Forgot password.
  static const String forgotPassword = 'forgot-password';

  /// System maintenance / emergency lockdown.
  static const String maintenance = 'maintenance';

  // ============================================================
  // Mobile App - Main Navigation
  // ============================================================

  /// Home screen (shell with bottom nav).
  static const String home = 'home';

  /// Feed tab.
  static const String feed = 'feed';

  /// Discovery tab.
  static const String discover = 'discover';

  /// Profile tab.
  static const String profile = 'profile';

  // ============================================================
  // Mobile App - Club
  // ============================================================

  /// Club detail screen.
  static const String clubDetail = 'club-detail';

  /// Club application form.
  static const String clubApply = 'club-apply';

  /// Club members list.
  static const String clubMembers = 'club-members';

  // ============================================================
  // Mobile App - Event
  // ============================================================

  /// Event detail screen.
  static const String eventDetail = 'event-detail';

  /// Event registration.
  static const String eventRegister = 'event-register';

  /// QR check-in screen.
  static const String eventCheckIn = 'event-check-in';

  // ============================================================
  // Mobile App - Profile
  // ============================================================

  /// Edit profile.
  static const String editProfile = 'edit-profile';

  /// Settings.
  static const String settings = 'settings';

  /// My badges.
  static const String myBadges = 'my-badges';

  /// Digital ID.
  static const String digitalId = 'digital-id';

  // ============================================================
  // Admin Dashboard
  // ============================================================

  /// Admin dashboard home.
  static const String adminDashboard = 'admin-dashboard';

  /// Admin - Club registry.
  static const String adminClubs = 'admin-clubs';

  /// Admin - Event oversight.
  static const String adminEvents = 'admin-events';

  /// Admin - User management.
  static const String adminUsers = 'admin-users';

  /// Admin - Reports.
  static const String adminReports = 'admin-reports';

  /// Admin - Health scores.
  static const String adminHealth = 'admin-health';
}

/// Route paths (for use in GoRoute definitions).
///
/// These are the actual URL paths, not the route names.
abstract final class RoutePaths {
  // Auth
  static const String login = '/login';
  static const String register = '/register';
  static const String verifyOtp = '/verify-otp';
  static const String forgotPassword = '/forgot-password';
  static const String maintenance = '/maintenance';

  // Mobile - Shell
  static const String home = '/';
  static const String feed = '/feed';
  static const String discover = '/discover';
  static const String profile = '/profile';

  // Mobile - Club
  static const String clubDetail = '/club/:id';
  static const String clubApply = '/club/:id/apply';
  static const String clubMembers = '/club/:id/members';

  // Mobile - Event
  static const String eventDetail = '/event/:id';
  static const String eventRegister = '/event/:id/register';
  static const String eventCheckIn = '/event/:id/check-in';

  // Mobile - Profile subroutes
  static const String editProfile = '/profile/edit';
  static const String settings = '/profile/settings';
  static const String myBadges = '/profile/badges';
  static const String digitalId = '/profile/digital-id';

  // Admin
  static const String adminDashboard = '/admin';
  static const String adminClubs = '/admin/clubs';
  static const String adminEvents = '/admin/events';
  static const String adminUsers = '/admin/users';
  static const String adminReports = '/admin/reports';
  static const String adminHealth = '/admin/health';
}
