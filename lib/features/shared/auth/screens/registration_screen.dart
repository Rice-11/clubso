/// Multi-step registration wizard for CLUBSO students.
///
/// Steps: Email → OTP → Full Name → Username → Password → Academic → Interests
///
/// Flow:
///  - New user     → signInWithOtp(shouldCreateUser:true)  → OtpType.signup
///  - Returning user (incomplete setup) → signInWithOtp(shouldCreateUser:false) → OtpType.email
///  - Already registered → show error, redirect to login
///
/// After OTP verification a Supabase session is created. navBlockedProvider is
/// set to true at that point so GoRouter never interrupts the wizard. It is
/// cleared on the final step (or when the screen is disposed).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import '../../../../core/constants/constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_chips.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/auth_providers.dart';
import '../repositories/auth_repository.dart';
import '../../../../features/mobile/profile/providers/profile_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────────────────

const _kYears = ['Year 1', 'Year 2', 'Year 3', 'Year 4'];
const _kSemesters = ['Semester 1', 'Semester 2', 'Semester 3'];

// Faculty list is fetched dynamically from the universities table after the
// email domain is validated — see _onEmailNext(). No hardcoded list here.

// ─────────────────────────────────────────────────────────────────────────────
// Step enum
// ─────────────────────────────────────────────────────────────────────────────

enum _Step { email, otp, fullName, username, password, academic, interests }

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key, this.onExitToLogin});

  /// Optional callback used by the embedded login PageView flow.
  ///
  /// When provided, step-1 back exits registration by switching the parent
  /// PageView to the login page instead of route navigation.
  final VoidCallback? onExitToLogin;

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _pageCtrl = PageController();
  _Step _step = _Step.email;
  bool _isLoading = false;

  // Cached setters captured in initState() — ref is invalid during dispose().
  late final void Function(bool) _setNavBlocked;
  late final void Function(bool) _setRegistrationLocked;

  // Which OTP type was issued — set during _onEmailNext based on user status.
  OtpType _otpType = OtpType.signup;

  // Collected data
  String _email = '';
  String _firstName = '';
  String _lastName = '';
  String _username = '';
  String _password = '';
  String _academicYear = '';
  String _semester = '';
  String _faculty = '';
  String _programme = '';
  List<String> _interests = const [];
  String? _universityId;

  /// Faculty options fetched from the universities table after domain validation.
  /// Empty when the university has no faculty data — falls back to free-text.
  List<String> _faculties = const [];

  // Text controllers
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _facultyCtrl =
      TextEditingController(); // used when university has no faculty list
  final _programmeCtrl = TextEditingController();
  final _studentIdCtrl = TextEditingController();

  // Focus nodes (step-to-step and field-to-field keyboard flow).
  final _emailFocus = FocusNode();
  final _otpFocus = FocusNode();
  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  final _facultyFocus = FocusNode();
  final _programmeFocus = FocusNode();
  final _studentIdFocus = FocusNode();

  bool _obscurePassword = true;
  final bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    // Capture setters while ref is valid — Riverpod forbids ref.read() in dispose().
    _setNavBlocked = ref.read(navBlockedProvider.notifier).set;
    _setRegistrationLocked = ref.read(registrationLockedProvider.notifier).set;
  }

  @override
  void dispose() {
    // Unblock the router as a safety-net for users who back out mid-wizard.
    // Must be deferred via microtask — Riverpod forbids modifying providers
    // during the widget-tree finalization phase (dispose runs inside
    // BuildOwner.finalizeTree, which is still a "build frame" to Riverpod).
    Future.microtask(() {
      _setNavBlocked(false);
      _setRegistrationLocked(false);
    });
    _pageCtrl.dispose();
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _facultyCtrl.dispose();
    _programmeCtrl.dispose();
    _studentIdCtrl.dispose();
    _emailFocus.dispose();
    _otpFocus.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _facultyFocus.dispose();
    _programmeFocus.dispose();
    _studentIdFocus.dispose();
    super.dispose();
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  FocusNode? _firstFocusForStep(_Step step) {
    switch (step) {
      case _Step.email:
        return _emailFocus;
      case _Step.otp:
        return _otpFocus;
      case _Step.fullName:
        return _firstNameFocus;
      case _Step.username:
        return _usernameFocus;
      case _Step.password:
        return _passwordFocus;
      case _Step.academic:
        return _faculties.isEmpty ? _facultyFocus : null;
      case _Step.interests:
        return null;
    }
  }

  void _requestFocusForStep(_Step step) {
    final focusNode = _firstFocusForStep(step);
    if (focusNode == null || !mounted) return;
    FocusScope.of(context).requestFocus(focusNode);
  }

  void _advance() {
    if (_step.index >= _Step.values.length - 1) return;
    final next = _Step.values[_step.index + 1];
    FocusScope.of(context).unfocus();
    // Lock the parent PageView swipe as soon as the user leaves the email step,
    // preventing an accidental swipe from erasing their registration progress.
    if (_step == _Step.email) _setRegistrationLocked(true);
    setState(() => _step = next);
    _pageCtrl
        .animateToPage(
          next.index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        )
        .whenComplete(() {
          if (!mounted) return;
          if (_step != next) return;
          _requestFocusForStep(next);
        });
  }

  Future<void> _exitToLogin() async {
    final hasSession = SupabaseService.isAuthenticated;

    if (hasSession) {
      // Keep redirects frozen while revoking the partial registration session.
      _setNavBlocked(true);
      try {
        await AuthRepository.instance.signOut();
      } catch (e) {
        _setNavBlocked(false);
        if (mounted) {
          AppToast.showError(
            context,
            'Unable to return to login right now. Please try again.',
          );
        }
        return;
      }
    }

    _setNavBlocked(false);
    _setRegistrationLocked(false);
    ref.read(pendingTwoFactorEmailProvider.notifier).set(null);

    if (!mounted) return;
    final onExitToLogin = widget.onExitToLogin;
    if (onExitToLogin != null) {
      onExitToLogin();
      return;
    }
    context.goNamed(RouteNames.login);
  }

  Future<void> _back() async {
    if (_step == _Step.email) {
      await _exitToLogin();
      return;
    }
    final prev = _Step.values[_step.index - 1];
    FocusScope.of(context).unfocus();
    // Unlock the parent PageView swipe when returning to the email step so the
    // user can swipe back to login from there if they change their mind.
    if (prev == _Step.email) _setRegistrationLocked(false);
    setState(() => _step = prev);
    _pageCtrl
        .animateToPage(
          prev.index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        )
        .whenComplete(() {
          if (!mounted) return;
          if (_step != prev) return;
          _requestFocusForStep(prev);
        });
  }

  // ── Step handlers ───────────────────────────────────────────────────────────

  Future<void> _onEmailNext() async {
    final email = _emailCtrl.text.trim();
    if (!RegExp(r'^[\w\-\.]+@[\w\-\.]+\.[a-z]{2,}$').hasMatch(email)) {
      AppToast.showError(context, 'Enter a valid email address');
      return;
    }
    final domain = email.split('@').last;
    setState(() => _isLoading = true);
    try {
      // 1. Validate university domain — exact case-insensitive match.
      //    Previously used ILIKE '%$domain' which matched multiple universities
      //    sharing a domain suffix (e.g. 'um.edu.my' also matched 'iium.edu.my').
      //    .maybeSingle() throws when multiple rows are returned.
      final row = await SupabaseService.client
          .from(Tables.universities)
          .select('id')
          .filter('domain', 'ilike', domain)
          .maybeSingle();
      if (!mounted) return;
      if (row == null) {
        AppToast.showError(
          context,
          'Email domain not recognised. Please use your university email.',
        );
        return;
      }
      _universityId = row['id'] as String;

      // 2. Fetch the faculty list for this university from the faculty table.
      //    Empty result is valid — the academic step falls back to free-text.
      final facultyRows = await SupabaseService.client
          .from(Tables.faculty)
          .select('name')
          .eq('university_id', _universityId!)
          .order('name');
      if (!mounted) return;
      _faculties = (facultyRows as List<dynamic>)
          .map((r) => (r as Map<String, dynamic>)['name'] as String)
          .toList();
      _email = email;

      // 2. RBAC gate — block students from registering with an admin email.
      final eligibility = await AuthRepository.instance
          .checkEmailRegistrationEligibility(email);
      if (!mounted) return;
      if (eligibility.isAdminEmail) {
        AppToast.showError(
          context,
          'This email is registered as an administrator. Please use the Admin Portal.',
        );
        return;
      }

      // 3. Check if this email already has an auth account.
      final status = await AuthRepository.instance.checkRegistrationStatus(
        email,
      );

      if (!mounted) return;

      if (status.complete) {
        // Already fully registered — don't allow re-registration.
        AppToast.showError(
          context,
          'An account with this email already exists. Please log in.',
        );
        return;
      }

      if (status.exists) {
        // Returning user — incomplete setup. Send a magic-link OTP so they
        // can re-enter the wizard from the beginning.
        await AuthRepository.instance.signInWithOtp(
          email: email,
          shouldCreateUser: false,
        );
        _otpType = OtpType.email;
      } else {
        // Brand new user — send a signup confirmation OTP.
        await AuthRepository.instance.signInWithOtp(
          email: email,
          shouldCreateUser: true,
        );
        _otpType = OtpType.signup;
      }

      _advance();
    } on AppException catch (e) {
      if (mounted) AppToast.showError(context, e.message);
    } catch (_) {
      if (mounted) {
        AppToast.showError(context, 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onOtpNext() async {
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      AppToast.showError(context, 'Enter the 6-digit code from your email');
      return;
    }
    setState(() => _isLoading = true);
    try {
      await AuthRepository.instance.verifyOtp(
        email: _email,
        token: code,
        type: _otpType,
      );

      // Session is now live. Block GoRouter redirects for the rest of the
      // wizard so auth-state changes don't kick the user out mid-flow.
      _setNavBlocked(true);

      _advance();
    } on AppException catch (e) {
      if (mounted) AppToast.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onNameNext() {
    _firstName = _firstNameCtrl.text.trim();
    _lastName = _lastNameCtrl.text.trim();
    if (_firstName.isEmpty || _lastName.isEmpty) {
      AppToast.showError(context, 'Please enter your full name');
      return;
    }
    _advance();
  }

  void _onUsernameNext() {
    _username = _usernameCtrl.text.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(_username)) {
      AppToast.showError(
        context,
        'Username must be 3–20 characters: letters, numbers, underscores only',
      );
      return;
    }
    _advance();
  }

  void _onPasswordNext() {
    _password = _passwordCtrl.text;
    final error = _validatePassword(_password);
    if (error != null) {
      AppToast.showError(context, error);
      return;
    }
    if (_password != _confirmCtrl.text) {
      AppToast.showError(context, 'Passwords do not match');
      return;
    }
    _advance();
  }

  static String? _validatePassword(String p) {
    if (p.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(p)) {
      return 'Must include an uppercase letter';
    }
    if (!RegExp(r'[a-z]').hasMatch(p)) return 'Must include a lowercase letter';
    if (!RegExp(r'[0-9]').hasMatch(p)) return 'Must include a digit';
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\\/~`]').hasMatch(p)) {
      return 'Must include a special character';
    }
    return null;
  }

  void _onAcademicNext() {
    _programme = _programmeCtrl.text.trim();
    // When no faculty picker list exists, read from the free-text controller.
    if (_faculties.isEmpty) _faculty = _facultyCtrl.text.trim();
    if (_academicYear.isEmpty ||
        _semester.isEmpty ||
        _faculty.isEmpty ||
        _programme.isEmpty ||
        _studentIdCtrl.text.trim().isEmpty) {
      AppToast.showError(context, 'Please fill in all fields');
      return;
    }
    _advance();
  }

  String? _validateInterestSelection() {
    final count = _interests.length;
    if (count < InterestCatalog.minSelection) {
      return 'Please choose at least ${InterestCatalog.minSelection} interests.';
    }
    if (count > InterestCatalog.maxSelection) {
      return 'Please keep your selection to ${InterestCatalog.maxSelection} interests.';
    }
    return null;
  }

  Future<void> _onInterestsDone() async {
    final interestError = _validateInterestSelection();
    if (interestError != null) {
      AppToast.showError(context, interestError);
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _completeRegistration();
      if (mounted) {
        // Force a fresh profile load so the feed/profile screens see the
        // username, programme, year and semester just written to the DB.
        // profileProvider loaded during OTP verification when no student
        // record existed yet — it must be refreshed now.
        await ref.read(profileProvider.notifier).loadMyProfile();

        // Unblock the router BEFORE navigating so it can handle the /feed route.
        _setNavBlocked(false);
        if (mounted) context.goNamed(RouteNames.feed);
      }
    } on AppException catch (e) {
      if (mounted) AppToast.showError(context, e.message);
    } catch (_) {
      if (mounted) {
        AppToast.showError(context, 'Registration failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _completeRegistration() async {
    final client = SupabaseService.client;
    final userId = SupabaseService.currentUser!.id;

    // Get the auto-created profile id (from on_auth_user_created trigger).
    final profileRow = await client
        .from(Tables.profile)
        .select('id')
        .eq('user_id', userId)
        .single();
    final profileId = profileRow['id'] as String;

    // Update profile with name, username, and interests.
    // username lives in the profile table — also stored in auth metadata below
    // for any code that reads it from userMetadata.
    await client
        .from(Tables.profile)
        .update({
          'full_name': '$_firstName $_lastName',
          'username': _username,
          'interests': _interests,
        })
        .eq('id', profileId);

    // Upsert student record — handles both first-time and returning users who
    // may already have a partial student row from a previous attempt.
    final yearNum =
        int.tryParse(_academicYear.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1;
    final semNum =
        int.tryParse(_semester.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1;

    await client.from(Tables.student).upsert({
      'profile_id': profileId,
      'student_id_number': _studentIdCtrl.text.trim(),
      'faculty': _faculty,
      'program': _programme,
      'academic_year': yearNum,
      'semester': semNum,
      'university_id': _universityId,
    }, onConflict: 'profile_id');

    // Set password + mark registration complete in auth metadata.
    // This is the ONLY place the password is set, so it triggers exactly
    // one "password changed" email at the very end.
    await AuthRepository.instance.updateUser(
      password: _password,
      data: {'username': _username, 'registration_complete': true},
    );
  }

  // ── Dropdown picker ─────────────────────────────────────────────────────────

  Future<void> _showPicker(
    String title,
    List<String> options,
    String current,
    ValueChanged<String> onPick,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _PickerSheet(
        title: title,
        options: options,
        selected: current,
        onPick: (val) {
          onPick(val);
          Navigator.pop(ctx);
        },
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Register'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 18, color: AppColors.black),
          onPressed: _isLoading ? null : _back,
        ),
      ),
      body: PageView(
        controller: _pageCtrl,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildEmailStep(),
          _buildOtpStep(),
          _buildNameStep(),
          _buildUsernameStep(),
          _buildPasswordStep(),
          _buildAcademicStep(),
          _buildInterestsStep(),
        ],
      ),
      bottomNavigationBar: _step == _Step.interests
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _isLoading ? null : _onInterestsDone,
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.black,
                            ),
                          )
                        : const Text(
                            'Get started',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  // ── Step builders ───────────────────────────────────────────────────────────

  Widget _buildEmailStep() {
    return _StepLayout(
      headline: 'Ready to find your people?',
      subtitleParts: const [
        ('Let\'s start with your ', false),
        ('university email.', true),
      ],
      children: [
        _RegField(
          controller: _emailCtrl,
          focusNode: _emailFocus,
          hint: 'University Email',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onEmailNext(),
          suffixIcon: _isLoading
              ? const _LoadingIcon()
              : _ArrowIcon(onTap: _onEmailNext),
        ),
        const SizedBox(height: 8),
        const Text(
          'A verification code will be sent to the email',
          style: TextStyle(fontSize: 12, color: AppColors.greyDark),
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    return _StepLayout(
      headline: 'Check your inbox',
      subtitleParts: [
        const ('We sent a 6-digit code to\n', false),
        (_email.isEmpty ? 'your email.' : _email, true),
      ],
      children: [
        _RegField(
          controller: _otpCtrl,
          focusNode: _otpFocus,
          hint: 'Verification Code',
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onOtpNext(),
          suffixIcon: _isLoading
              ? const _LoadingIcon()
              : _ArrowIcon(onTap: _onOtpNext),
        ),
      ],
    );
  }

  Widget _buildNameStep() {
    return _StepLayout(
      headline: 'Full legal name',
      subtitleParts: const [
        ('Keep it real - we know who ', false),
        ('you', true),
        (' are.', false),
      ],
      children: [
        _RegField(
          controller: _firstNameCtrl,
          focusNode: _firstNameFocus,
          hint: 'First Name',
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _RegField(
          controller: _lastNameCtrl,
          focusNode: _lastNameFocus,
          hint: 'Last Name',
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onNameNext(),
          suffixIcon: _ArrowIcon(onTap: _onNameNext),
        ),
      ],
    );
  }

  Widget _buildUsernameStep() {
    return _StepLayout(
      headline: 'Display name',
      subtitleParts: const [
        ('Be ', false),
        ('yourself', true),
        (' - or make something up.', false),
      ],
      children: [
        _RegField(
          controller: _usernameCtrl,
          focusNode: _usernameFocus,
          hint: 'Username',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onUsernameNext(),
          suffixIcon: _ArrowIcon(onTap: _onUsernameNext),
        ),
      ],
    );
  }

  Widget _buildPasswordStep() {
    return _StepLayout(
      headline: 'Password',
      subtitleParts: const [
        ('Something ', false),
        ('secure', true),
        (', we won\'t even know', false),
      ],
      children: [
        _RegField(
          controller: _passwordCtrl,
          focusNode: _passwordFocus,
          hint: 'Password',
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AppColors.greyDark,
              size: 20,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: 12),
        _RegField(
          controller: _confirmCtrl,
          focusNode: _confirmFocus,
          hint: 'Confirm Password',
          obscureText: _obscureConfirm,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onPasswordNext(),
          suffixIcon: _ArrowIcon(onTap: _onPasswordNext),
        ),
      ],
    );
  }

  Widget _buildAcademicStep() {
    return _StepLayout(
      headline: 'Academic Details',
      subtitleParts: const [
        ('Tell us about your ', false),
        ('studies', true),
        (' at your university.', false),
      ],
      children: [
        Row(
          children: [
            Expanded(
              child: _DropdownField(
                hint: 'Year',
                value: _academicYear,
                onTap: () => _showPicker(
                  'Academic Year',
                  _kYears,
                  _academicYear,
                  (v) => setState(() => _academicYear = v),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DropdownField(
                hint: 'Semester',
                value: _semester,
                onTap: () => _showPicker(
                  'Semester',
                  _kSemesters,
                  _semester,
                  (v) => setState(() => _semester = v),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Show a picker when the university has a faculty list, otherwise
        // fall back to a free-text field (handles universities without data).
        if (_faculties.isNotEmpty)
          _DropdownField(
            hint: 'Faculty',
            value: _faculty,
            onTap: () => _showPicker(
              'Faculty',
              _faculties,
              _faculty,
              (v) => setState(() => _faculty = v),
            ),
          )
        else
          _RegField(
            controller: _facultyCtrl,
            focusNode: _facultyFocus,
            hint: 'Faculty',
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
        const SizedBox(height: 12),
        _RegField(
          controller: _programmeCtrl,
          focusNode: _programmeFocus,
          hint: 'Programme / Major',
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _RegField(
          controller: _studentIdCtrl,
          focusNode: _studentIdFocus,
          hint: 'Student ID Number',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onAcademicNext(),
          suffixIcon: _ArrowIcon(onTap: _onAcademicNext),
        ),
      ],
    );
  }

  Widget _buildInterestsStep() {
    final validInterestCount = InterestCatalog.isValidSelectionCount(
      _interests.length,
    );

    return _StepLayout(
      headline: 'What are you into?',
      subtitleParts: const [
        ('Helps us find ', false),
        ('the right clubs', true),
        (' for you.', false),
      ],
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: InterestCatalog.options.map((interest) {
            final selected = _interests.contains(interest);
            return SelectionChip(
              label: interest,
              selected: selected,
              onTap: () {
                if (!selected &&
                    _interests.length >= InterestCatalog.maxSelection) {
                  AppToast.showError(
                    context,
                    'You can choose up to ${InterestCatalog.maxSelection} interests.',
                  );
                  return;
                }
                setState(() {
                  _interests = selected
                      ? (List.of(_interests)..remove(interest))
                      : (List.of(_interests)..add(interest));
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Text(
          'Selected ${_interests.length} · Choose ${InterestCatalog.minSelection} to ${InterestCatalog.maxSelection}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: validInterestCount ? AppColors.greyDark : AppColors.warning,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared step layout
// ─────────────────────────────────────────────────────────────────────────────

class _StepLayout extends StatelessWidget {
  const _StepLayout({
    required this.headline,
    required this.subtitleParts,
    required this.children,
    this.bottomPadding = 48,
  });

  final String headline;
  final List<(String, bool)> subtitleParts;
  final List<Widget> children;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 50;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: keyboardVisible ? 20 : height * 0.17),
          Text(
            headline,
            style: TextStyle(
              fontSize: keyboardVisible ? 20 : 24,
              fontWeight: FontWeight.bold,
              color: AppColors.black,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          if (!keyboardVisible)
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.greyDark,
                  height: 1.4,
                ),
                children: subtitleParts
                    .map(
                      (p) => TextSpan(
                        text: p.$1,
                        style: p.$2
                            ? const TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.bold,
                              )
                            : null,
                      ),
                    )
                    .toList(),
              ),
            ),
          SizedBox(height: keyboardVisible ? 16 : height * 0.09),
          ...children,
          SizedBox(height: bottomPadding),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom rounded text field
// ─────────────────────────────────────────────────────────────────────────────

class _RegField extends StatelessWidget {
  const _RegField({
    required this.controller,
    required this.hint,
    this.focusNode,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.onSubmitted,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String hint;
  final FocusNode? focusNode;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.black, width: 0.5),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      onSubmitted: onSubmitted,
      style: const TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: AppColors.black,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 16,
          color: Color(0xFFADB5BD),
        ),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 15,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.grey, width: 0.5),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dropdown field — looks like _RegField but opens a picker on tap
// ─────────────────────────────────────────────────────────────────────────────

class _DropdownField extends StatelessWidget {
  const _DropdownField({
    required this.hint,
    required this.value,
    required this.onTap,
  });

  final String hint;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.black, width: 0.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasValue ? value : hint,
                style: TextStyle(
                  fontSize: hasValue ? 15 : 14,
                  color: hasValue ? AppColors.black : AppColors.greyDark,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              color: AppColors.greyDark,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Suffix icon helpers
// ─────────────────────────────────────────────────────────────────────────────

class _ArrowIcon extends StatelessWidget {
  const _ArrowIcon({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_forward, color: AppColors.brand, size: 20),
      onPressed: onTap,
    );
  }
}

class _LoadingIcon extends StatelessWidget {
  const _LoadingIcon();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(14),
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.brand,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Picker bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _PickerSheet extends StatelessWidget {
  const _PickerSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.onPick,
  });

  final String title;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.grey,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.45,
          ),
          child: ListView(
            shrinkWrap: true,
            children: options
                .map(
                  (opt) => ListTile(
                    title: Text(opt),
                    trailing: opt == selected
                        ? const Icon(
                            Icons.check,
                            color: AppColors.brand,
                            size: 18,
                          )
                        : null,
                    onTap: () => onPick(opt),
                  ),
                )
                .toList(),
          ),
        ),
        SizedBox(height: MediaQuery.of(context).viewInsets.bottom + 16),
      ],
    );
  }
}
