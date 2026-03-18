/// Custom exception classes for CLUBSO.
///
/// Provides a hierarchy of exceptions for different error scenarios.
/// Use these instead of generic exceptions for better error handling.
library;

/// Base exception class for all CLUBSO errors.
///
/// All custom exceptions extend this class.
sealed class AppException implements Exception {
  const AppException(this.message, {this.originalError, this.stackTrace});

  /// Human-readable error message.
  final String message;

  /// The original error that caused this exception, if any.
  final Object? originalError;

  /// Stack trace from the original error, if available.
  final StackTrace? stackTrace;

  @override
  String toString() => 'AppException: $message';
}

/// Exception for authentication-related errors.
///
/// Examples: invalid credentials, session expired, OTP invalid.
final class AuthException extends AppException {
  const AuthException(super.message, {super.originalError, super.stackTrace});

  /// User not found.
  factory AuthException.userNotFound() => const AuthException('User not found');

  /// Invalid credentials.
  factory AuthException.invalidCredentials() =>
      const AuthException('Invalid email or password');

  /// Session expired.
  factory AuthException.sessionExpired() =>
      const AuthException('Your session has expired. Please sign in again.');

  /// OTP invalid or expired.
  factory AuthException.invalidOtp() =>
      const AuthException('Invalid or expired verification code');

  /// Account locked due to too many failed attempts.
  factory AuthException.accountLocked(int minutes) =>
      AuthException('Account locked. Try again in $minutes minutes.');

  /// Email not verified.
  factory AuthException.emailNotVerified() =>
      const AuthException('Please verify your email before signing in');

  @override
  String toString() => 'AuthException: $message';
}

/// Exception for network-related errors.
///
/// Examples: no internet, timeout, server unreachable.
final class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  /// No internet connection.
  factory NetworkException.noConnection() => const NetworkException(
    'No internet connection. Please check your network.',
  );

  /// Request timed out.
  factory NetworkException.timeout() =>
      const NetworkException('Request timed out. Please try again.');

  /// Server error.
  factory NetworkException.serverError([String? details]) =>
      NetworkException('Server error${details != null ? ': $details' : ''}');

  @override
  String toString() => 'NetworkException: $message';
}

/// Exception for validation errors.
///
/// Examples: invalid input, missing required field, format error.
final class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    this.field,
    super.originalError,
    super.stackTrace,
  });

  /// The field that failed validation, if applicable.
  final String? field;

  /// Required field is empty.
  factory ValidationException.required(String fieldName) =>
      ValidationException('$fieldName is required', field: fieldName);

  /// Invalid email format.
  factory ValidationException.invalidEmail() => const ValidationException(
    'Please enter a valid email address',
    field: 'email',
  );

  /// Email must be university email.
  factory ValidationException.notUniversityEmail(String domain) =>
      ValidationException(
        'Please use your university email (@$domain)',
        field: 'email',
      );

  /// Password too weak.
  factory ValidationException.weakPassword() => const ValidationException(
    'Password must be at least 8 characters with numbers and letters',
    field: 'password',
  );

  @override
  String toString() =>
      'ValidationException: $message${field != null ? ' (field: $field)' : ''}';
}

/// Exception for permission/authorization errors.
///
/// Examples: RLS policy violation, role not allowed, university mismatch.
final class PermissionException extends AppException {
  const PermissionException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  /// User doesn't have permission for this action.
  factory PermissionException.notAllowed() => const PermissionException(
    'You do not have permission to perform this action',
  );

  /// User must be a member of the club.
  factory PermissionException.notMember() =>
      const PermissionException('You must be a member of this club');

  /// User must be a leader of the club.
  factory PermissionException.notLeader() =>
      const PermissionException('Only club leaders can perform this action');

  /// User is from a different university.
  factory PermissionException.universityMismatch() => const PermissionException(
    'This content is not available at your university',
  );

  @override
  String toString() => 'PermissionException: $message';
}

/// Exception for resource not found errors.
///
/// Examples: club not found, event deleted, user profile missing.
final class NotFoundException extends AppException {
  const NotFoundException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  /// Generic not found.
  factory NotFoundException.resource(String resourceType, [String? id]) =>
      NotFoundException(
        '$resourceType not found${id != null ? ' (id: $id)' : ''}',
      );

  /// Club not found.
  factory NotFoundException.club([String? id]) =>
      NotFoundException.resource('Club', id);

  /// Event not found.
  factory NotFoundException.event([String? id]) =>
      NotFoundException.resource('Event', id);

  /// Profile not found.
  factory NotFoundException.profile([String? id]) =>
      NotFoundException.resource('Profile', id);

  @override
  String toString() => 'NotFoundException: $message';
}

/// Exception for business rule violations.
///
/// Examples: max clubs reached, application expired, duplicate action.
final class BusinessRuleException extends AppException {
  const BusinessRuleException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  /// Maximum clubs reached.
  factory BusinessRuleException.maxClubsReached(int max) =>
      BusinessRuleException('You can only join up to $max clubs');

  /// Application already exists.
  factory BusinessRuleException.duplicateApplication() =>
      const BusinessRuleException(
        'You already have a pending application for this club',
      );

  /// Already a member.
  factory BusinessRuleException.alreadyMember() =>
      const BusinessRuleException('You are already a member of this club');

  /// Application expired.
  factory BusinessRuleException.applicationExpired() =>
      const BusinessRuleException('This application has expired');

  /// Event registration closed.
  factory BusinessRuleException.registrationClosed() =>
      const BusinessRuleException('Registration for this event has closed');

  /// Event at capacity.
  factory BusinessRuleException.eventFull() =>
      const BusinessRuleException('This event is at full capacity');

  /// Club is suspended — not accepting applications.
  factory BusinessRuleException.clubSuspended() =>
      const BusinessRuleException(
        'This club is currently suspended and not accepting applications',
      );

  /// Club is not active (dissolved, pending, etc).
  factory BusinessRuleException.clubNotActive() =>
      const BusinessRuleException(
        'This club is not currently accepting applications',
      );

  @override
  String toString() => 'BusinessRuleException: $message';
}
