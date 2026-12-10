/// Handles all Supabase sign-in, sign-up, OTP, and password actions for both mobile and admin.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/errors/errors.dart' as app_errors;
import '../../../../core/services/services.dart';

class RegistrationStatus {
  const RegistrationStatus({required this.exists, required this.complete});

  final bool exists;

  /// Whether this user finished all registration steps.
  final bool complete;
}

class AuthRepository {
  AuthRepository._();

  static final AuthRepository instance = AuthRepository._();

  GoTrueClient get _auth => SupabaseService.auth;
  User? get currentUser => _auth.currentUser;
  bool get isAuthenticated => currentUser != null;
  Stream<AuthState> get authStateChanges => _auth.onAuthStateChange;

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

  Future<void> resendOtp({required String email, required OtpType type}) async {
    try {
      await _auth.resend(email: email, type: type);
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      throw app_errors.AuthException(e.message, originalError: e);
    }
  }

  /// Asks the server whether this email already has an account and finished signing up.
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
      // If the check fails, treat the email as a brand-new user so sign-up isn't blocked.
      return const RegistrationStatus(exists: false, complete: false);
    }
  }

  /// Checks if this email is already used by an admin or student; returns false on errors so a hiccup never blocks sign-up.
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

  /// Returns true if the signed-in user is marked as an admin; returns false on errors so login isn't blocked.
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

  /// Sends a 6-digit code to [email].
  /// Set [shouldCreateUser] to false for 2FA or password reset so unknown emails don't accidentally create accounts.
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

  /// Updates the user's password or account metadata (used to set a new password and clear the reset flag together).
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

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
