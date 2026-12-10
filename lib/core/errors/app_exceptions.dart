/// Custom error types used across CLUBSO.
library;

sealed class AppException implements Exception {
  const AppException(this.message, {this.originalError, this.stackTrace});

  final String message;

  final Object? originalError;

  final StackTrace? stackTrace;

  @override
  String toString() => 'AppException: $message';
}

final class AuthException extends AppException {
  const AuthException(super.message, {super.originalError, super.stackTrace});

  factory AuthException.userNotFound() => const AuthException('User not found');

  factory AuthException.invalidCredentials() =>
      const AuthException('Invalid email or password');

  factory AuthException.sessionExpired() =>
      const AuthException('Your session has expired. Please sign in again.');

  factory AuthException.invalidOtp() =>
      const AuthException('Invalid or expired verification code');

  factory AuthException.accountLocked(int minutes) =>
      AuthException('Account locked. Try again in $minutes minutes.');

  factory AuthException.emailNotVerified() =>
      const AuthException('Please verify your email before signing in');

  @override
  String toString() => 'AuthException: $message';
}

final class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  factory NetworkException.noConnection() => const NetworkException(
    'No internet connection. Please check your network.',
  );

  factory NetworkException.timeout() =>
      const NetworkException('Request timed out. Please try again.');

  factory NetworkException.serverError([String? details]) =>
      NetworkException('Server error${details != null ? ': $details' : ''}');

  @override
  String toString() => 'NetworkException: $message';
}

final class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    this.field,
    super.originalError,
    super.stackTrace,
  });

  final String? field;

  factory ValidationException.required(String fieldName) =>
      ValidationException('$fieldName is required', field: fieldName);

  factory ValidationException.invalidEmail() => const ValidationException(
    'Please enter a valid email address',
    field: 'email',
  );

  factory ValidationException.notUniversityEmail(String domain) =>
      ValidationException(
        'Please use your university email (@$domain)',
        field: 'email',
      );

  factory ValidationException.weakPassword() => const ValidationException(
    'Password must be at least 8 characters with numbers and letters',
    field: 'password',
  );

  @override
  String toString() =>
      'ValidationException: $message${field != null ? ' (field: $field)' : ''}';
}

final class PermissionException extends AppException {
  const PermissionException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  factory PermissionException.notAllowed() => const PermissionException(
    'You do not have permission to perform this action',
  );

  factory PermissionException.notMember() =>
      const PermissionException('You must be a member of this club');

  factory PermissionException.notLeader() =>
      const PermissionException('Only club leaders can perform this action');

  factory PermissionException.universityMismatch() => const PermissionException(
    'This content is not available at your university',
  );

  @override
  String toString() => 'PermissionException: $message';
}

final class NotFoundException extends AppException {
  const NotFoundException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  factory NotFoundException.resource(String resourceType, [String? id]) =>
      NotFoundException(
        '$resourceType not found${id != null ? ' (id: $id)' : ''}',
      );

  factory NotFoundException.club([String? id]) =>
      NotFoundException.resource('Club', id);

  factory NotFoundException.event([String? id]) =>
      NotFoundException.resource('Event', id);

  factory NotFoundException.profile([String? id]) =>
      NotFoundException.resource('Profile', id);

  @override
  String toString() => 'NotFoundException: $message';
}

final class BusinessRuleException extends AppException {
  const BusinessRuleException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  factory BusinessRuleException.maxClubsReached(int max) =>
      BusinessRuleException('You can only join up to $max clubs');

  factory BusinessRuleException.duplicateApplication() =>
      const BusinessRuleException(
        'You already have a pending application for this club',
      );

  factory BusinessRuleException.alreadyMember() =>
      const BusinessRuleException('You are already a member of this club');

  factory BusinessRuleException.applicationExpired() =>
      const BusinessRuleException('This application has expired');

  factory BusinessRuleException.registrationClosed() =>
      const BusinessRuleException('Registration for this event has closed');

  factory BusinessRuleException.eventFull() =>
      const BusinessRuleException('This event is at full capacity');

  factory BusinessRuleException.clubSuspended() =>
      const BusinessRuleException(
        'This club is currently suspended and not accepting applications',
      );

  factory BusinessRuleException.clubNotActive() =>
      const BusinessRuleException(
        'This club is not currently accepting applications',
      );

  @override
  String toString() => 'BusinessRuleException: $message';
}
