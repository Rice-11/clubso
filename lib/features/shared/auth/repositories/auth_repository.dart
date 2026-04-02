/// Authentication repository for CLUBSO.
///
/// Handles all Supabase auth operations. Used by both mobile and admin.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart' as app_errors;
import '../../../../core/services/services.dart';

/// Result of checking an email's registration status.
class RegistrationStatus {
  const RegistrationStatus({required this.exists, required this.complete});

  /// Whether an auth user with this email exists at all.
  final bool exists;

  /// Whether that user has finished the registration wizard
  /// (i.e., `registration_complete = true` in auth metadata).
  final bool complete;
}

/// Repository for authentication operations.
///
/// This is a skeleton - methods will be implemented as features are built.
/// Both mobile and admin apps use this for auth.
class AuthRepository {
  AuthRepository._();

  static final AuthRepository instance = AuthRepository._();

  /// Supabase auth client.
  GoTrueClient get _auth => SupabaseService.auth;

  /// Currently signed-in user.
  User? get currentUser => _auth.currentUser;

  /// Whether a user is signed in.
  bool get isAuthenticated => currentUser != null;

  /// Stream of auth state changes.
  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

  // ============================================================
  // Sign In
  // ============================================================

  /// Signs in with email and password.
  ///
  /// Throws [app_errors.AuthException] on failure.
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw app_errors.AuthException.invalidCredentials();
      }

      return response.user!;
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  // ============================================================
  // Sign Up
  // ============================================================

  /// Signs up with email and password.
  ///
  /// Sends a verification OTP to the email.
  /// Throws [app_errors.AuthException] on failure.
  Future<User> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _auth.signUp(email: email, password: password);

      if (response.user == null) {
        throw const app_errors.AuthException('Failed to create account');
      }

      return response.user!;
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  // ============================================================
  // OTP Verification
  // ============================================================

  /// Verifies an email OTP.
  ///
  /// Throws [app_errors.AuthException] on failure.
  Future<User> verifyOtp({
    required String email,
    required String token,
    required OtpType type,
  }) async {
    try {
      final response = await _auth.verifyOTP(
        email: email,
        token: token,
        type: type,
      );

      if (response.user == null) {
        throw app_errors.AuthException.invalidOtp();
      }

      return response.user!;
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  /// Resends the email OTP.
  Future<void> resendOtp({required String email, required OtpType type}) async {
    try {
      await _auth.resend(email: email, type: type);
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  // ============================================================
  // Password Reset
  // ============================================================

  /// Sends a password reset email.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  // ============================================================
  // Registration status check
  // ============================================================

  /// Checks whether [email] already has an auth account and whether that
  /// account has finished the registration wizard.
  ///
  /// Calls the `check_registration_status` Postgres RPC (SECURITY DEFINER)
  /// which can read `auth.users` server-side without exposing sensitive data.
  Future<RegistrationStatus> checkRegistrationStatus(String email) async {
    try {
      final result =
          await SupabaseService.client.rpc(
                'check_registration_status',
                params: {'p_email': email},
              )
              as Map<String, dynamic>;
      return RegistrationStatus(
        exists: result['exists'] as bool? ?? false,
        complete: result['complete'] as bool? ?? false,
      );
    } catch (e) {
      // If the RPC fails for any reason, treat as unknown new user so the
      // normal signup path is used (safe default).
      return const RegistrationStatus(exists: false, complete: false);
    }
  }

  // ============================================================
  // RBAC registration eligibility
  // ============================================================

  /// Checks whether [email] is already registered under a conflicting role.
  ///
  /// Calls the `check_email_registration_eligibility` RPC. Fails open (returns
  /// all false) so a DB error never blocks a legitimate registration attempt.
  Future<({bool isAdminEmail, bool isStudentEmail})>
      checkEmailRegistrationEligibility(String email) async {
    try {
      final result = await SupabaseService.client.rpc(
        'check_email_registration_eligibility',
        params: {'p_email': email},
      ) as Map<String, dynamic>;
      return (
        isAdminEmail: result['is_admin_email'] as bool? ?? false,
        isStudentEmail: result['is_student_email'] as bool? ?? false,
      );
    } catch (_) {
      return (isAdminEmail: false, isStudentEmail: false);
    }
  }

  // ============================================================
  // Admin detection
  // ============================================================

  /// Returns true if the currently signed-in user has [is_admin = true]
  /// on their profile row.
  ///
  /// Only meaningful after a successful [signInWithEmail] call.
  /// Fails silently to false so a DB hiccup never blocks login.
  Future<bool> isAdminAccount() async {
    final userId = currentUser?.id;
    if (userId == null) return false;
    try {
      final result = await SupabaseService.client
          .from(Tables.profile)
          .select('is_admin')
          .eq('user_id', userId)
          .maybeSingle();
      return result?['is_admin'] as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  // ============================================================
  // OTP Sign-In (passwordless / 2FA / password recovery)
  // ============================================================

  /// Sends a one-time password to [email].
  ///
  /// Set [shouldCreateUser] to false for 2FA / password recovery flows
  /// where the account must already exist (OWASP: avoids account enumeration
  /// side-channel via error differences).
  Future<void> signInWithOtp({
    required String email,
    bool shouldCreateUser = true,
  }) async {
    try {
      await _auth.signInWithOtp(
        email: email,
        shouldCreateUser: shouldCreateUser,
      );
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    } catch (e) {
      throw app_errors.NetworkException.serverError(e.toString());
    }
  }

  // ============================================================
  // Update User (password / metadata)
  // ============================================================

  /// Updates the current user's password and/or user metadata.
  ///
  /// Used by the reset-password flow to set a new password and clear the
  /// `pending_password_reset` metadata flag in one call.
  Future<void> updateUser({
    String? password,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _auth.updateUser(UserAttributes(password: password, data: data));
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  // ============================================================
  // Sign Out
  // ============================================================

  /// Signs out the current user.
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
