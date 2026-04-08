/// Route name constants for CLUBSO.
///
/// Use these constants instead of hardcoded strings for navigation.
library;

/// Marker passed as GoRouter `extra` when a push originates from the Leader
/// Quick Actions swipe gesture.  Routes that receive this value use a
/// slide-from-left transition instead of the default slide-from-right.
const kSwipeFromLeft = 'swipe_from_left';

/// Route name constants.
///
/// Usage:
/// ```dart
/// context.goNamed(RouteNames.home);
/// context.pushNamed(RouteNames.clubDetail, pathParameters: {'id': clubId});
/// ```
abstract final class RouteNames {
  // ============================================================
  // Bootstrap / Splash
  // ============================================================

  /// App splash screen (bootstrap gate).
  static const String splash = 'splash';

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
  // Debug / Dev Tools
  // ============================================================

  /// UI preview catalog (debug only).
  static const String uiCatalog = 'ui-catalog';

  // ============================================================
  // Mobile App - Main Navigation
  // ============================================================

  /// Home screen (shell with bottom nav).
  static const String home = 'home';

  /// Feed tab.
  static const String feed = 'feed';

  /// Discovery tab.
  static const String discover = 'discover';

  /// Discover search screen.
  static const String discoverSearch = 'discover-search';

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

  /// Club dashboard (leader view).
  static const String clubDashboard = 'club-dashboard';

  /// Club documents screen.
  static const String clubDocuments = 'club-documents';

  /// My clubs list.
  static const String myClubs = 'my-clubs';

  /// My applications list.
  static const String myApplications = 'my-applications';

  /// Leader view of pending applications.
  static const String leaderApplications = 'leader-applications';

  /// Leader event-planning assistant (President/VP).
  static const String leaderAssistant = 'leader-assistant';

  /// Leadership transfer screen.
  static const String leadershipTransfer = 'leadership-transfer';

  /// Comment moderation screen (leader).
  static const String commentModeration = 'comment-moderation';

  /// Club events list (leader view).
  static const String clubEvents = 'club-events';

  // ============================================================
  // Mobile App - Event
  // ============================================================

  /// Event detail screen.
  static const String eventDetail = 'event-detail';

  /// Event registration.
  static const String eventRegister = 'event-register';

  /// QR check-in screen.
  static const String eventCheckIn = 'event-check-in';

  /// Create/edit event screen.
  static const String createEvent = 'create-event';

  /// Event registrations list (leader).
  static const String eventRegistrations = 'event-registrations';

  /// Presence marking screen (volunteer events).
  static const String presenceMarking = 'presence-marking';

  /// My registered events.
  static const String myEvents = 'my-events';

  /// Club leader view of occupied venue timetable.
  static const String venueTimetable = 'venue-timetable';

  /// Moment bucket (shared photo album).
  static const String momentBucket = 'moment-bucket';

  // ============================================================
  // Mobile App - Social
  // ============================================================

  /// Create post screen.
  static const String createPost = 'create-post';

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

  /// Change password.
  static const String changePassword = 'change-password';

  /// Notification preferences.
  static const String notificationPrefs = 'notification-prefs';

  /// Participation summary / co-curricular portfolio.
  static const String participationSummary = 'participation-summary';

  /// Public profile of another student.
  static const String publicProfile = 'public-profile';

  // ============================================================
  // Mobile App - Notifications
  // ============================================================

  /// Notification centre.
  static const String notifications = 'notifications';

  // ============================================================
  // Mobile App - Timetable
  // ============================================================

  /// My timetable weekly view.
  static const String timetable = 'timetable';

  /// Timetable sync / import (WebView extractor).
  static const String timetableImport = 'timetable-import';

  // ============================================================
  // Mobile App - AI Assistant
  // ============================================================

  /// AI assistant chat screen.
  static const String aiAssistant = 'ai-assistant';

  /// Leader AI assistant for event planning.
  static const String leaderAssistant = 'leader-assistant';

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

  /// Admin - Individual club action / operations page.
  static const String adminClubAction = 'admin-club-action';

  /// Admin - Login screen.
  static const String adminLogin = 'admin-login';

  /// Admin - OTP verification (2FA after password auth).
  static const String adminVerifyOtp = 'admin-verify-otp';
}

/// Route paths (for use in GoRoute definitions).
///
/// These are the actual URL paths, not the route names.
abstract final class RoutePaths {
  // Bootstrap
  static const String splash = '/splash';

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
  static const String discoverSearch = '/discover/search';
  static const String profile = '/profile';

  // Mobile - Club
  static const String clubDetail = '/club/:id';
  static const String clubApply = '/club/:id/apply';
  static const String clubMembers = '/club/:id/members';
  static const String clubDashboard = '/club/:id/dashboard';
  static const String clubDocuments = '/club/:id/documents';
  static const String myClubs = '/my-clubs';
  static const String myApplications = '/my-applications';
  static const String leaderApplications = '/club/:id/applications';
  static const String leaderAssistant = '/club/:id/assistant';
  static const String leadershipTransfer = '/club/:id/transfer';
  static const String commentModeration = '/club/:id/moderation';
  static const String clubEvents = '/club/:id/events';

  // Mobile - Event
  static const String eventDetail = '/event/:id';
  static const String eventRegister = '/event/:id/register';
  static const String eventCheckIn = '/event/:id/check-in';
  static const String createEvent = '/event/create';
  static const String eventRegistrations = '/event/:id/registrations';
  static const String presenceMarking = '/event/:id/presence';
  static const String myEvents = '/my-events';
  static const String venueTimetable = '/event/venue-timetable';
  static const String momentBucket = '/event/:id/moments';

  // Mobile - Social
  static const String createPost = '/post/create';

  // Mobile - Profile subroutes
  static const String editProfile = '/profile/edit';
  static const String settings = '/profile/settings';
  static const String myBadges = '/profile/badges';
  static const String digitalId = '/profile/digital-id';
  static const String changePassword = '/profile/change-password';
  static const String notificationPrefs = '/profile/notification-prefs';
  static const String participationSummary = '/profile/participation';
  static const String publicProfile = '/profile/:id/view';

  // Mobile - Notifications
  static const String notifications = '/notifications';

  // Mobile - AI Assistant
  static const String aiAssistant = '/ai-assistant';

  // Mobile - Timetable
  static const String timetable = '/timetable';
  static const String timetableImport = '/timetable/import';

  // Debug
  static const String uiCatalog = '/ui-catalog';

  // Admin
  static const String adminDashboard = '/admin';
  static const String adminClubs = '/admin/clubs';
  static const String adminEvents = '/admin/events';
  static const String adminUsers = '/admin/users';
  static const String adminReports = '/admin/reports';
  static const String adminHealth = '/admin/health';
  static const String adminClubAction = '/admin/health/:id';
  static const String adminLogin = '/admin/login';

  /// Admin OTP verification (2FA after password auth).
  static const String adminVerifyOtp = '/admin/verify-otp';
}

