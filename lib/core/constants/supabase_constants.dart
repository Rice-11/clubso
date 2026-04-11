/// Supabase configuration for CLUBSO.
///
/// Contains connection details and table name constants.
/// Table names are defined here to prevent typos and enable refactoring.
///
/// ⚠️ IMPORTANT: Keep these constants in sync with the actual database schema!
/// Last synced: 2026-01-30
library;

/// Supabase connection configuration.
abstract final class SupabaseConfig {
  /// Supabase project URL.
  static const String url = 'https://jynbmqyqkxvopwjfpjxb.supabase.co';

  /// Supabase anonymous/public key.
  /// This key is safe to expose in client apps - RLS policies protect data.
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
      'eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp5bmJtcXlxa3h2b3B3amZwanhiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjY0NzMzNjIsImV4cCI6MjA4MjA0OTM2Mn0.'
      'YugmFhlPMmCn2xVkB0sl2e275D5M0GZ4gqbRV3D8JtU';
}

/// Database table names (28 tables total).
///
/// Use these constants instead of hardcoded strings to prevent typos
/// and enable easy refactoring.
///
/// Usage:
/// ```dart
/// SupabaseService.from(Tables.club).select();
/// ```
abstract final class Tables {
  // ============================================================
  // Core Domain (4 tables)
  // ============================================================

  /// Universities registered in the system.
  static const String universities = 'universities';

  /// Faculties belonging to a university.
  static const String faculty = 'faculty';

  /// User profiles (linked to Supabase Auth).
  static const String profile = 'profile';

  /// Student-specific data (academic info).
  static const String student = 'student';

  /// System-wide settings.
  static const String systemSettings = 'system_settings';

  // ============================================================
  // Club Domain (6 tables)
  // ============================================================

  /// Registered clubs.
  static const String club = 'club';

  /// Club membership records.
  static const String clubMemberships = 'club_memberships';

  /// Club join applications.
  static const String clubApplication = 'club_application';

  /// Club uploaded documents.
  static const String clubDocuments = 'club_documents';

  /// Leadership transfer requests.
  static const String leadershipTransferRequest = 'leadership_transfer';

  /// @deprecated Use [leadershipTransferRequest].
  @Deprecated('Use leadershipTransferRequest')
  static const String leadershipTransfer = leadershipTransferRequest;

  /// Club category lookup table.
  static const String clubCategories = 'club_categories';

  /// Club appeals/disputes (for check-in disputes and other appeals).
  static const String clubAppeals = 'club_appeals';

  // ============================================================
  // Event Domain (5 tables)
  // ============================================================

  /// Club events.
  static const String event = 'event';

  /// Event registration records.
  static const String eventRegistrations = 'event_registrations';

  /// Physical venues.
  static const String venues = 'venues';

  /// Event category lookup table.
  static const String eventCategories = 'event_categories';

  /// Venue type lookup table.
  static const String venueTypes = 'venue_types';

  // ============================================================
  // Social Domain (5 tables)
  // ============================================================

  /// Club posts/announcements.
  static const String posts = 'posts';

  /// Comments on posts.
  static const String postComments = 'post_comments';

  /// Moment/story collections.
  static const String momentBucket = 'moment_bucket';

  /// Photos within moments.
  static const String momentPhotos = 'moment_photos';

  /// Post type lookup table.
  static const String postTypes = 'post_types';

  /// Poll votes — one row per (voter, post).
  static const String postVotes = 'post_votes';

  // ============================================================
  // Gamification Domain (3 tables)
  // ============================================================

  /// Badge definitions.
  static const String badges = 'badges';

  /// Badge type lookup table.
  static const String badgeTypes = 'badge_types';

  /// Badges earned by students.
  static const String earnedBadges = 'earned_badges';

  // ============================================================
  // Admin Domain (6 tables)
  // ============================================================

  /// Admin-to-university association (multi-tenancy).
  static const String adminUser = 'admin_user';

  /// System notifications (student-facing).
  static const String notification = 'notification';

  /// Admin-facing notifications (conflict alerts, health warnings, etc.).
  static const String adminNotifications = 'admin_notifications';

  /// Notification recipients.
  static const String notificationRecipient = 'notification_recipient';

  /// User reports/moderation.
  static const String reports = 'reports';

  /// Administrative audit logs (FR 1.3).
  static const String auditLogs = 'audit_logs';

  /// Document type lookup table.
  static const String documentTypes = 'document_types';
}
