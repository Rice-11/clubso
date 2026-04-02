/// Authentication guard for route protection.
///
/// Pure Dart logic for role-based navigation control.
/// No side effects - stateless validation.
library;

import '../models/profile_model.dart';

/// Result of authentication guard check.
class AuthGuardResult {
  /// Whether the user is authorized.
  final bool isAuthorized;

  /// Route to navigate to (if authorized).
  final String? route;

  /// Error message (if unauthorized).
  final String? errorMessage;

  AuthGuardResult._({
    required this.isAuthorized,
    this.route,
    this.errorMessage,
  });

  /// Factory for authorized access.
  factory AuthGuardResult.authorized(String route) {
    return AuthGuardResult._(isAuthorized: true, route: route);
  }

  /// Factory for unauthorized access.
  factory AuthGuardResult.unauthorized(String message) {
    return AuthGuardResult._(isAuthorized: false, errorMessage: message);
  }
}

/// Authentication Guard for RBAC.
///
/// Usage:
/// ```dart
/// final result = AuthGuard.checkAuthAndNavigate(profile);
/// if (result.isAuthorized) {
///   Navigator.pushNamed(context, result.route!);
/// } else {
///   showError(result.errorMessage!);
/// }
/// ```
class AuthGuard {
  /// Check authentication status and determine navigation route.
  ///
  /// Returns:
  /// - Authorized with route '/dashboard' if user is super_admin or club_admin
  /// - Unauthorized with error message for any other role or null profile
  ///
  /// Both super_admin and club_admin reach the same dashboard shell.
  /// Feature-level gates (e.g. Provision Admin) enforce the super_admin
  /// distinction internally — the route guard only cares that the user
  /// is an admin of some kind.
  ///
  /// This method does NOT sign out users - that's the UI layer's responsibility.
  static AuthGuardResult checkAuthAndNavigate(ProfileModel? profile) {
    // Case 1: No profile (not authenticated)
    if (profile == null) {
      return AuthGuardResult.unauthorized('Not authenticated');
    }

    // Case 2: Any admin role - grant access
    if (profile.role == 'super_admin' || profile.role == 'club_admin') {
      return AuthGuardResult.authorized('/dashboard');
    }

    // Case 3: Any other role - deny access
    return AuthGuardResult.unauthorized(
      'Unauthorized: This area is restricted to administrators only',
    );
  }

  /// Check if a profile has super admin privileges.
  static bool isSuperAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin';
  }

  /// Check if a profile has any admin privileges.
  static bool isAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin' || profile.role == 'club_admin';
  }
}
