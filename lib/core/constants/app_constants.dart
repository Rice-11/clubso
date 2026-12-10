/// App-wide settings and business rules for CLUBSO.
library;

abstract final class AppConstants {
  static const String appName = 'CLUBSO';

  /// Keep in sync with pubspec.yaml.
  static const String appVersion = '0.1.0';

  static const int maxClubsPerStudent = 3;

  static const int applicationExpiryDays = 14;

  /// Days a student has to accept or decline after being approved.
  static const int approvalResponseDays = 7;

  static const int otpValidityMinutes = 5;

  static const int maxLoginAttempts = 5;

  static const int loginLockoutMinutes = 5;

  /// Max badges a student can pin on their profile.
  static const int maxShowcaseBadges = 3;

  static const int maxPhotosPerUserPerEvent = 2;

  /// Minutes before the event when check-in opens.
  static const int checkInBufferBefore = 30;

  /// Minutes after the event when check-in closes.
  static const int checkInBufferAfter = 30;

  /// Rooms cannot be booked before 10:00.
  static const int roomBookingStartHour = 10;

  /// Rooms cannot be booked after 18:00.
  static const int roomBookingEndHour = 18;

  /// Leaders must schedule events at least 14 days ahead.
  static const int minEventLeadDays = 14;

  /// Events cannot be scheduled more than 1 year ahead.
  static const int maxEventAdvanceDays = 365;

  /// Shows a warning if published fewer than 14 days before the event.
  static const int publishWarnBeforeDays = 14;

  /// Blocks publishing fewer than 5 days before the event; the leader must pick a new date.
  static const int publishBlockBeforeDays = 5;

  static const int apiTimeoutSeconds = 30;

  static const int maxAvatarSizeMB = 5;

  static const int maxDocumentSizeMB = 10;

  static const String avatarsBucket = 'avatars';

  static const String documentsBucket = 'documents';

  static const String clubImagesBucket = 'club-images';

  static const String eventImagesBucket = 'event-images';

  static const String momentsBucket = 'moments';

  static const String postImagesBucket = 'post-images';
}
