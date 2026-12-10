/// Route names and URL paths used across the app.
library;

/// Passed as extra data when swiping from Leader Quick Actions so the next page slides in from the left.
const kSwipeFromLeft = 'swipe_from_left';

abstract final class RouteNames {
  static const String splash = 'splash';

  static const String login = 'login';

  static const String register = 'register';

  static const String verifyOtp = 'verify-otp';

  static const String forgotPassword = 'forgot-password';

  static const String maintenance = 'maintenance';

  static const String uiCatalog = 'ui-catalog';

  static const String home = 'home';

  static const String feed = 'feed';

  static const String discover = 'discover';

  static const String discoverSearch = 'discover-search';

  static const String profile = 'profile';

  static const String clubDetail = 'club-detail';

  static const String clubApply = 'club-apply';

  static const String clubMembers = 'club-members';

  static const String clubDashboard = 'club-dashboard';

  static const String clubDocuments = 'club-documents';

  static const String myClubs = 'my-clubs';

  static const String myApplications = 'my-applications';

  static const String leaderApplications = 'leader-applications';

  static const String leaderAssistant = 'leader-assistant';

  static const String leadershipTransfer = 'leadership-transfer';

  static const String commentModeration = 'comment-moderation';

  static const String clubEvents = 'club-events';

  static const String eventDetail = 'event-detail';

  static const String eventRegister = 'event-register';

  static const String eventCheckIn = 'event-check-in';

  static const String createEvent = 'create-event';

  static const String eventRegistrations = 'event-registrations';

  static const String presenceMarking = 'presence-marking';

  static const String myEvents = 'my-events';

  /// Shows when campus venues are already booked.
  static const String venueTimetable = 'venue-timetable';

  /// Shared photo album for an event.
  static const String momentBucket = 'moment-bucket';

  static const String createPost = 'create-post';

  static const String editProfile = 'edit-profile';

  static const String settings = 'settings';

  static const String myBadges = 'my-badges';

  static const String digitalId = 'digital-id';

  static const String changePassword = 'change-password';

  static const String notificationPrefs = 'notification-prefs';

  /// Student's activity history summary.
  static const String participationSummary = 'participation-summary';

  static const String publicProfile = 'public-profile';

  static const String notifications = 'notifications';

  static const String timetable = 'timetable';

  /// Imports the student's class schedule from the school website.
  static const String timetableImport = 'timetable-import';

  static const String aiAssistant = 'ai-assistant';

  static const String adminDashboard = 'admin-dashboard';

  static const String adminClubs = 'admin-clubs';

  static const String adminEvents = 'admin-events';

  static const String adminUsers = 'admin-users';

  static const String adminReports = 'admin-reports';

  static const String adminHealth = 'admin-health';

  static const String adminClubAction = 'admin-club-action';

  static const String adminLogin = 'admin-login';

  /// Admin 2FA screen shown after password login.
  static const String adminVerifyOtp = 'admin-verify-otp';
}

abstract final class RoutePaths {
  static const String splash = '/splash';

  static const String login = '/login';
  static const String register = '/register';
  static const String verifyOtp = '/verify-otp';
  static const String forgotPassword = '/forgot-password';
  static const String maintenance = '/maintenance';

  static const String home = '/';
  static const String feed = '/feed';
  static const String discover = '/discover';
  static const String discoverSearch = '/discover/search';
  static const String profile = '/profile';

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

  static const String eventDetail = '/event/:id';
  static const String eventRegister = '/event/:id/register';
  static const String eventCheckIn = '/event/:id/check-in';
  static const String createEvent = '/event/create';
  static const String eventRegistrations = '/event/:id/registrations';
  static const String presenceMarking = '/event/:id/presence';
  static const String myEvents = '/my-events';
  static const String venueTimetable = '/event/venue-timetable';
  static const String momentBucket = '/event/:id/moments';

  static const String createPost = '/post/create';

  static const String editProfile = '/profile/edit';
  static const String settings = '/profile/settings';
  static const String myBadges = '/profile/badges';
  static const String digitalId = '/profile/digital-id';
  static const String changePassword = '/profile/change-password';
  static const String notificationPrefs = '/profile/notification-prefs';
  static const String participationSummary = '/profile/participation';
  static const String publicProfile = '/profile/:id/view';

  static const String notifications = '/notifications';

  static const String aiAssistant = '/ai-assistant';

  static const String timetable = '/timetable';
  static const String timetableImport = '/timetable/import';

  static const String uiCatalog = '/ui-catalog';

  static const String adminDashboard = '/admin';
  static const String adminClubs = '/admin/clubs';
  static const String adminEvents = '/admin/events';
  static const String adminUsers = '/admin/users';
  static const String adminReports = '/admin/reports';
  static const String adminHealth = '/admin/health';
  static const String adminClubAction = '/admin/health/:id';
  static const String adminLogin = '/admin/login';

  static const String adminVerifyOtp = '/admin/verify-otp';
}
