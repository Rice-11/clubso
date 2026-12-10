/// Checks whether a user's role allows opening the admin dashboard.
library;

import '../models/profile_model.dart';

class AuthGuardResult {
  final bool isAuthorized;

  final String? route;

  final String? errorMessage;

  AuthGuardResult._({
    required this.isAuthorized,
    this.route,
    this.errorMessage,
  });

  factory AuthGuardResult.authorized(String route) {
    return AuthGuardResult._(isAuthorized: true, route: route);
  }

  factory AuthGuardResult.unauthorized(String message) {
    return AuthGuardResult._(isAuthorized: false, errorMessage: message);
  }
}

class AuthGuard {
  /// Lets both super_admin and club_admin into the dashboard; only checks and never signs out.
  static AuthGuardResult checkAuthAndNavigate(ProfileModel? profile) {
    if (profile == null) {
      return AuthGuardResult.unauthorized('Not authenticated');
    }

    if (profile.role == 'super_admin' || profile.role == 'club_admin') {
      return AuthGuardResult.authorized('/dashboard');
    }

    return AuthGuardResult.unauthorized(
      'Unauthorized: This area is restricted to administrators only',
    );
  }

  static bool isSuperAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin';
  }

  static bool isAdmin(ProfileModel? profile) {
    if (profile == null) return false;
    return profile.role == 'super_admin' || profile.role == 'club_admin';
  }
}
