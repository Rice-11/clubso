/// Provision Admin Screen — FR 1.1 (Admin Provisioning / Access Control).
///
/// Allows a Super Admin to create a new admin account (super_admin or
/// club_admin) without signing out of the current session. The backend
/// creation is handled by the `provision-admin` Edge Function, which uses
/// the Supabase service-role key to call auth.admin.createUser().
///
/// Access restriction: Super Admin only. Club Admins see an access-denied
/// state rather than a navigation error — the sidebar item is always
/// visible, but the form is gated here in the screen.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, FunctionException;

import '../../../../core/services/auth_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../club_registry/providers/providers.dart';
import '../providers/universities_provider.dart';

// ════════════════════════════════════════════════════════════════
// Screen
// ════════════════════════════════════════════════════════════════

class ProvisionAdminScreen extends ConsumerStatefulWidget {
  const ProvisionAdminScreen({super.key});

  @override
  ConsumerState<ProvisionAdminScreen> createState() =>
      _ProvisionAdminScreenState();
}

class _ProvisionAdminScreenState extends ConsumerState<ProvisionAdminScreen> {
  // ── Password generator constants ─────────────────────────────
  // Excludes visually ambiguous chars (0/O, 1/l/I) for readability.
  static const _kPwChars =
      r'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789!@#$%^&*';
  static const _kPwLength = 12;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _selectedRole = 'club_admin';
  String? _selectedUniversityId;
  bool _passwordVisible = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _generatePassword();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ── Password Generator ───────────────────────────────────────

  /// Populates [_passwordController] with a cryptographically random
  /// [_kPwLength]-character password. Uses [Random.secure] so it is
  /// suitable for temporary credential generation.
  void _generatePassword() {
    final rng = Random.secure();
    _passwordController.text = List.generate(
      _kPwLength,
      (_) => _kPwChars[rng.nextInt(_kPwChars.length)],
    ).join();
  }

  // ── Submit ───────────────────────────────────────────────────

  String? _resolveAccessToken() => SupabaseService.client.auth.currentSession?.accessToken;

  Future<void> _handleSessionExpired() async {
    if (!mounted) return;
    _showError('Session expired. Please sign in again.');
    await AuthService().signOut();
  }

  Future<Map<dynamic, dynamic>> _invokeProvision({
    required String accessToken,
    required String email,
    required String password,
  }) async {
    final response = await SupabaseService.client.functions
        .invoke(
          'provision-admin',
          body: <String, dynamic>{
            'access_token': accessToken,
            'email': email,
            'password': password,
            'full_name': _nameController.text.trim(),
            'role': _selectedRole,
            if (_selectedRole == 'club_admin')
              'university_id': _selectedUniversityId,
          },
          headers: {'Authorization': 'Bearer $accessToken'},
        )
        .timeout(const Duration(seconds: 20));

    final data = response.data;
    if (data is Map) return data;
    throw Exception('Unexpected response from provisioning service.');
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showError('Please complete all required fields before submitting.');
      return;
    }
    if (_selectedRole == 'club_admin' && _selectedUniversityId == null) {
      _showError('Please select a university for this University Admin.');
      return;
    }

    setState(() => _isSubmitting = true);

    // Capture BEFORE any async gaps or controller clears below.
    final createdEmail = _emailController.text.trim();
    final createdPassword = _passwordController.text;

    try {
      final accessToken = _resolveAccessToken();
      if (accessToken == null) {
        await _handleSessionExpired();
        return;
      }

      Map<dynamic, dynamic> data;
      try {
        data = await _invokeProvision(
          accessToken: accessToken,
          email: createdEmail,
          password: createdPassword,
        );
      } on FunctionException catch (e) {
        if (e.status != 401) rethrow;
        final refreshed = await SupabaseService.client.auth
            .refreshSession()
            .timeout(const Duration(seconds: 10));
        final retryToken =
            refreshed.session?.accessToken ??
            SupabaseService.client.auth.currentSession?.accessToken;
        if (retryToken == null) {
          await _handleSessionExpired();
          return;
        }
        data = await _invokeProvision(
          accessToken: retryToken,
          email: createdEmail,
          password: createdPassword,
        );
      }

      if (data['success'] != true) {
        final message = data['error'] is String
            ? data['error'] as String
            : 'Provisioning failed. Please try again.';
        throw Exception(message);
      }

      // Success — supabase_flutter 2.x throws FunctionException on non-2xx,
      // so reaching this line means the function returned 2xx.
      if (!mounted) return;
      _formKey.currentState?.reset();
      _nameController.clear();
      _emailController.clear();
      setState(() {
        _selectedRole = 'club_admin';
        _selectedUniversityId = null;
      });
      _generatePassword(); // fresh password ready for the next provisioning

      _showSuccessDialog(email: createdEmail, password: createdPassword);
    } on FunctionException catch (e) {
      // supabase_flutter 2.x — e.details is the parsed JSON body from the function.
      if (!mounted) return;
      final details = e.details;
      var msg = e.toString();
      if (details is Map) {
        final error = details['error'] ?? details['message'];
        if (error is String && error.trim().isNotEmpty) {
          msg = error;
        }
      }
      if (e.status == 401) {
        await _handleSessionExpired();
        return;
      }
      _showError(msg);
    } on AuthException {
      await _handleSessionExpired();
    } on TimeoutException {
      if (mounted) {
        _showError('Provision request timed out. Please try again.');
      }
    } on SocketException catch (e) {
      if (mounted) _showError('Network error: ${e.message}');
    } on HttpException catch (e) {
      if (mounted) _showError('HTTP error: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString().replaceFirst('Exception: ', '');
      // On Flutter Web, an unresolvable host or undeployed function surfaces
      // as an XHR / fetch error — surface that directly instead of masking it.
      if (raw.toLowerCase().contains('failed to fetch') ||
          raw.toLowerCase().contains('xmlhttprequest error') ||
          raw.toLowerCase().contains('clientexception')) {
        _showError('Cannot reach the Edge Function. Verify it is deployed.');
      } else {
        _showError(raw);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessDialog({required String email, required String password}) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _CredentialSuccessDialog(email: email, password: password),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 20),
            SizedBox(width: 8),
            Text('Provisioning Failed'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(adminProfileProvider);
    final theme = Theme.of(context);

    final isSuperAdmin = profileAsync.when(
      data: (p) => p?.isSuperAdmin ?? false,
      loading: () => false,
      error: (_, _) => false,
    );

    if (profileAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!isSuperAdmin) {
      return _buildAccessDenied(theme);
    }

    return _buildForm(theme);
  }

  // ── Access Denied ────────────────────────────────────────────

  Widget _buildAccessDenied(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              size: 36,
              color: AppColors.danger,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Super Admin Access Required',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Only Super Admins can provision new admin accounts.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Form ─────────────────────────────────────────────────────

  Widget _buildForm(ThemeData theme) {
    final universitiesAsync = ref.watch(allUniversitiesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(theme),
              const SizedBox(height: 32),

              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Full Name ──────────────────────────
                        _buildFieldLabel('Full Name'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: _inputDecoration(
                            hint: 'e.g. Jane Smith',
                            icon: Icons.person_outline_rounded,
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Full name is required'
                              : null,
                        ),
                        const SizedBox(height: 20),

                        // ── Email ──────────────────────────────
                        _buildFieldLabel('Email Address'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: _inputDecoration(
                            hint: 'admin@university.edu',
                            icon: Icons.email_outlined,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Email is required';
                            }
                            if (!v.contains('@') || !v.contains('.')) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // ── Temporary Password ─────────────────
                        _buildFieldLabel('Temporary Password'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: !_passwordVisible,
                          decoration:
                              _inputDecoration(
                                hint: 'Auto-generated',
                                icon: Icons.lock_outline_rounded,
                              ).copyWith(
                                // Two action buttons: show/hide + regenerate.
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        _passwordVisible
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 18,
                                      ),
                                      tooltip: _passwordVisible
                                          ? 'Hide password'
                                          : 'Show password',
                                      onPressed: () => setState(
                                        () => _passwordVisible =
                                            !_passwordVisible,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.refresh_rounded,
                                        size: 18,
                                      ),
                                      tooltip: 'Generate new password',
                                      onPressed: _isSubmitting
                                          ? null
                                          : () => setState(_generatePassword),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                ),
                              ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Password is required';
                            }
                            if (v.length < 8) {
                              return 'Password must be at least 8 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // ── Role ───────────────────────────────
                        // selectedItemBuilder decouples the CLOSED button
                        // display (compact single-line) from the OPEN menu
                        // items (full two-line _RoleOption). Without this,
                        // the two-line widget is squeezed into the input
                        // decoration area and overflows by ~14px.
                        _buildFieldLabel('Role'),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          key: ValueKey(_selectedRole),
                          initialValue: _selectedRole,
                          isExpanded: true,
                          // null → each menu item sizes to its intrinsic height.
                          itemHeight: null,
                          selectedItemBuilder: (context) => [
                            _buildRoleCompact(
                              'University Admin',
                              AppColors.info,
                              Icons.admin_panel_settings_rounded,
                            ),
                            _buildRoleCompact(
                              'Super Admin',
                              AppColors.award,
                              Icons.star_rounded,
                            ),
                          ],
                          decoration: _inputDecoration(
                            hint: 'Select role',
                            icon: Icons.badge_outlined,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'club_admin',
                              child: _RoleOption(
                                label: 'University Admin',
                                subtitle: 'Manages one university campus',
                                color: AppColors.info,
                                icon: Icons.admin_panel_settings_rounded,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'super_admin',
                              child: _RoleOption(
                                label: 'Super Admin',
                                subtitle: 'Full system-wide access',
                                color: AppColors.award,
                                icon: Icons.star_rounded,
                              ),
                            ),
                          ],
                          onChanged: _isSubmitting
                              ? null
                              : (v) => setState(() {
                                  _selectedRole = v!;
                                  _selectedUniversityId = null;
                                }),
                        ),
                        const SizedBox(height: 4),

                        // ── University (animated, club_admin only) ─
                        AnimatedSize(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          child: _selectedRole == 'club_admin'
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 16),
                                    _buildFieldLabel('University'),
                                    const SizedBox(height: 8),
                                    universitiesAsync.when(
                                      loading: () => const SizedBox(
                                        height: 56,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                      error: (e, st) => _UniversityErrorTile(
                                        onRetry: () => ref.invalidate(
                                          allUniversitiesProvider,
                                        ),
                                      ),
                                      data: (unis) =>
                                          DropdownButtonFormField<String>(
                                            key: ValueKey(
                                              _selectedUniversityId,
                                            ),
                                            initialValue: _selectedUniversityId,
                                            isExpanded: true,
                                            decoration: _inputDecoration(
                                              hint: 'Select university',
                                              icon: Icons.school_outlined,
                                            ),
                                            items: unis
                                                .map(
                                                  (u) => DropdownMenuItem(
                                                    value: u.id,
                                                    child: Text(u.name),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: _isSubmitting
                                                ? null
                                                : (v) => setState(
                                                    () =>
                                                        _selectedUniversityId =
                                                            v,
                                                  ),
                                            validator: (_) =>
                                                (_selectedRole ==
                                                        'club_admin' &&
                                                    _selectedUniversityId ==
                                                        null)
                                                ? 'University is required for this role'
                                                : null,
                                          ),
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 32),

                        // ── Submit ─────────────────────────────
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: _isSubmitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.brand,
                              foregroundColor: AppColors.black,
                              disabledBackgroundColor: AppColors.brand
                                  .withValues(alpha: 0.45),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: _isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.black,
                                    ),
                                  )
                                : const Icon(
                                    Icons.person_add_rounded,
                                    size: 20,
                                  ),
                            label: Text(
                              _isSubmitting
                                  ? 'Creating account…'
                                  : 'Provision Administrator',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              _buildInfoNote(theme),
            ],
          ),
        ),
      ),
    );
  }

  // ── Sub-builders ─────────────────────────────────────────────

  Widget _buildHeader(ThemeData theme) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.brand.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.person_add_rounded,
            color: AppColors.brand,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Provision Admin Account',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Create a new University Admin or Super Admin',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.greyDark,
      ),
    );
  }

  /// Compact single-line widget shown in the CLOSED role dropdown.
  ///
  /// [selectedItemBuilder] uses this so the dropdown button area only
  /// needs to fit one line of text — no overflow possible.
  Widget _buildRoleCompact(String label, Color color, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: color,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      isDense: true,
      filled: true,
      fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
        alpha: 0.4,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
    );
  }

  Widget _buildInfoNote(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'The new admin will be able to sign in immediately with the '
              'provided credentials. Share the temporary password securely — '
              'it is not sent by email. Every provisioning action is recorded '
              'in the system audit trail.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.warning,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Credential Success Dialog
// ════════════════════════════════════════════════════════════════

/// Full-screen dialog shown after a successful provisioning.
///
/// Displays the new admin's email and generated password with per-field
/// copy buttons and a single "Copy All Credentials" action. Dismissed
/// only via the explicit "Done" button — `barrierDismissible: false` —
/// so the super admin cannot accidentally close it before copying.
class _CredentialSuccessDialog extends StatelessWidget {
  const _CredentialSuccessDialog({required this.email, required this.password});

  final String email;
  final String password;

  Future<void> _copyAll(BuildContext context) async {
    const portalUrl = 'https://admin.clubso.com';
    final text = 'Portal: $portalUrl\nEmail: $email\nPassword: $password';
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_rounded, color: AppColors.white, size: 16),
            SizedBox(width: 8),
            Text('Credentials copied to clipboard'),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      // Zero content padding — we lay out the card manually for full control.
      contentPadding: EdgeInsets.zero,
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Success header band ────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.07),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Admin Provisioned Successfully',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Copy these credentials and share them securely.',
                    style: TextStyle(fontSize: 13, color: AppColors.greyDark),
                  ),
                ],
              ),
            ),

            // ── Credential rows + actions ──────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CredentialRow(label: 'Email', value: email),
                  const SizedBox(height: 8),
                  _CredentialRow(
                    label: 'Password',
                    value: password,
                    isPassword: true,
                  ),

                  const SizedBox(height: 16),

                  // ── Warning note ───────────────────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 15,
                          color: AppColors.danger,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'The password cannot be recovered after closing '
                            'this dialog. Copy it before dismissing.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.danger,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Copy All button ────────────────────────
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () => _copyAll(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: AppColors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text(
                        'Copy All Credentials',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Credential Row
// ════════════════════════════════════════════════════════════════

/// Single credential field row with an optional reveal toggle and a
/// per-field copy button.
class _CredentialRow extends StatefulWidget {
  const _CredentialRow({
    required this.label,
    required this.value,
    this.isPassword = false,
  });

  final String label;
  final String value;
  final bool isPassword;

  @override
  State<_CredentialRow> createState() => _CredentialRowState();
}

class _CredentialRowState extends State<_CredentialRow> {
  bool _obscure = true;

  Future<void> _copyField() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.label} copied'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final display = (widget.isPassword && _obscure)
        ? '•' * widget.value.length.clamp(0, 16)
        : widget.value;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          // Label column (fixed width for alignment)
          SizedBox(
            width: 72,
            child: Text(
              widget.label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.greyDark,
              ),
            ),
          ),

          // Value (monospace for password)
          Expanded(
            child: Text(
              display,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                fontFamily: widget.isPassword ? 'monospace' : null,
                letterSpacing: widget.isPassword && !_obscure ? 0.5 : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Reveal toggle (password only)
          if (widget.isPassword)
            IconButton(
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 16,
              ),
              tooltip: _obscure ? 'Show' : 'Hide',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              onPressed: () => setState(() => _obscure = !_obscure),
            ),

          // Copy individual field
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 16),
            tooltip: 'Copy ${widget.label}',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            onPressed: _copyField,
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Helper widgets
// ════════════════════════════════════════════════════════════════

/// Two-line role option used inside the OPEN role dropdown menu.
///
/// Only rendered in the open menu (via [DropdownMenuItem.child]).
/// The closed button uses [_buildRoleCompact] via [selectedItemBuilder]
/// to avoid overflow inside the input decoration's constrained area.
class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  final String label;
  final String subtitle;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: color,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: color.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shown when the universities fetch fails.
class _UniversityErrorTile extends StatelessWidget {
  const _UniversityErrorTile({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.danger,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Failed to load universities.',
              style: TextStyle(fontSize: 13, color: AppColors.danger),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Retry', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
