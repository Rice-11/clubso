/// App-wide constants for CLUBSO.
///
/// This file contains configuration values used across the entire application.
/// Modify values here to change app-wide behavior.
library;

/// Application configuration constants.
abstract final class AppConstants {
  // ============================================================
  // App Identity
  // ============================================================

  /// Application name displayed in UI.
  static const String appName = 'CLUBSO';

  /// Application version (sync with pubspec.yaml).
  static const String appVersion = '0.1.0';

  // ============================================================
  // Business Rules
  // ============================================================

  /// Maximum number of clubs a student can join.
  /// Reference: class_specifications.md - Business Rules
  static const int maxClubsPerStudent = 3;

  /// Days before a pending application expires.
  /// Reference: ClubApplication.isExpired()
  static const int applicationExpiryDays = 14;

  /// Days a student has to accept/decline an approved application.
  /// Reference: club_management_spec.md - C6
  static const int approvalResponseDays = 7;

  /// OTP validity in minutes.
  /// Reference: account_management_specs.md - Step 2
  static const int otpValidityMinutes = 5;

  /// Number of failed login attempts before lockout.
  /// Reference: account_management_specs.md - C6
  static const int maxLoginAttempts = 5;

  /// Lockout duration in minutes after max failed attempts.
  static const int loginLockoutMinutes = 5;

  /// Maximum showcase badges a student can display on profile.
  /// Reference: account_management_specs.md - C22
  static const int maxShowcaseBadges = 3;

  // ============================================================
  // Event Settings
  // ============================================================

  /// Maximum photos a student can upload per event MomentBucket.
  /// Reference: social_spec.md - S7
  static const int maxPhotosPerUserPerEvent = 2;

  /// Check-in buffer time before event (minutes).
  /// Reference: event_management_spec.md - Check-in Buffer
  static const int checkInBufferBefore = 30;

  /// Check-in buffer time after event (minutes).
  static const int checkInBufferAfter = 30;

  /// Fixed room-booking window start hour (24h format).
  /// Physical venue bookings always begin at 10:00.
  static const int roomBookingStartHour = 10;

  /// Fixed room-booking window end hour (24h format).
  /// Physical venue bookings always end at 18:00.
  static const int roomBookingEndHour = 18;

  /// Minimum lead time required when scheduling a new event (days).
  /// Leaders must schedule events at least 14 days in advance.
  static const int minEventLeadDays = 14;

  /// Maximum scheduling horizon for new events (days).
  /// Events cannot be scheduled more than one year ahead.
  static const int maxEventAdvanceDays = 365;

  /// Publish warning threshold (days before event start).
  /// Publishing inside this window shows an explicit warning.
  static const int publishWarnBeforeDays = 14;

  /// Publish hard block threshold (days before event start).
  /// Publishing is blocked inside this window; leader must reschedule.
  static const int publishBlockBeforeDays = 5;

  // ============================================================
  // API & Network
  // ============================================================

  /// Default API timeout in seconds.
  static const int apiTimeoutSeconds = 30;

  /// Maximum file upload size in MB for avatars.
  static const int maxAvatarSizeMB = 5;

  /// Maximum file upload size in MB for club documents.
  static const int maxDocumentSizeMB = 10;

  // ============================================================
  // Storage Paths
  // ============================================================

  /// Supabase Storage bucket for user avatars.
  static const String avatarsBucket = 'avatars';

  /// Supabase Storage bucket for club documents.
  static const String documentsBucket = 'documents';

  /// Supabase Storage bucket for club images.
  static const String clubImagesBucket = 'club-images';

  /// Supabase Storage bucket for event images.
  static const String eventImagesBucket = 'event-images';

  /// Supabase Storage bucket for moment photos.
  static const String momentsBucket = 'moments';

  /// Supabase Storage bucket for post images.
  static const String postImagesBucket = 'post-images';
}
