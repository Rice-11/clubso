/// Supabase project keys and database table names (keep in sync with the database).
library;

abstract final class SupabaseConfig {
  static const String url = 'https://jynbmqyqkxvopwjfpjxb.supabase.co';

  /// Public key safe to put in the app because database security rules protect data.
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
      'eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp5bmJtcXlxa3h2b3B3amZwanhiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjY0NzMzNjIsImV4cCI6MjA4MjA0OTM2Mn0.'
      'YugmFhlPMmCn2xVkB0sl2e275D5M0GZ4gqbRV3D8JtU';
}

abstract final class Tables {
  static const String universities = 'universities';

  static const String faculty = 'faculty';

  static const String profile = 'profile';

  static const String student = 'student';

  static const String systemSettings = 'system_settings';

  static const String club = 'club';

  static const String clubMemberships = 'club_memberships';

  static const String clubApplication = 'club_application';

  static const String clubDocuments = 'club_documents';

  static const String leadershipTransferRequest = 'leadership_transfer';

  @Deprecated('Use leadershipTransferRequest')
  static const String leadershipTransfer = leadershipTransferRequest;

  static const String clubCategories = 'club_categories';

  static const String clubAppeals = 'club_appeals';

  static const String event = 'event';

  static const String eventRegistrations = 'event_registrations';

  static const String venues = 'venues';

  static const String eventCategories = 'event_categories';

  static const String venueTypes = 'venue_types';

  static const String posts = 'posts';

  static const String postComments = 'post_comments';

  static const String momentBucket = 'moment_bucket';

  static const String momentPhotos = 'moment_photos';

  static const String postTypes = 'post_types';

  /// One vote row per user and post.
  static const String postVotes = 'post_votes';

  static const String badges = 'badges';

  static const String badgeTypes = 'badge_types';

  static const String earnedBadges = 'earned_badges';

  /// Links admins to their university so each university only sees its own data.
  static const String adminUser = 'admin_user';

  /// Alerts shown to students.
  static const String notification = 'notification';

  /// Alerts for admins (like room conflicts or struggling clubs).
  static const String adminNotifications = 'admin_notifications';

  static const String notificationRecipient = 'notification_recipient';

  static const String reports = 'reports';

  static const String auditLogs = 'audit_logs';

  static const String documentTypes = 'document_types';
}
