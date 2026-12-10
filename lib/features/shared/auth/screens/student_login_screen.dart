/// Student login screen with swipe-to-register, 5-attempt lockout, and optional 2FA.
library;

import 'dart:async';
import 'dart:math' as math;

import '../../../../core/dev_tools_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/login_transition_provider.dart';
import '../../../mobile/social/providers/social_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/pulse_loading_button.dart';
import '../providers/auth_providers.dart';
import '../repositories/auth_repository.dart';
import '../../../mobile/profile/providers/profile_provider.dart';
import '../../../mobile/profile/repositories/profile_repository.dart';
import 'registration_screen.dart';

class _LoginState {
  const _LoginState({
    this.isLoading = false,
    this.errorMessage,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  final bool isLoading;
  final String? errorMessage;
  final int failedAttempts;
  final DateTime? lockedUntil;

  bool get isLocked =>
      lockedUntil != null && DateTime.now().isBefore(lockedUntil!);

  _LoginState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    int? failedAttempts,
    DateTime? lockedUntil,
  }) {
    return _LoginState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
    );
  }
}

class _LoginController extends Notifier<_LoginState> {
  @override
  _LoginState build() => const _LoginState();

  Future<bool> signIn({required String email, required String password}) async {
    if (state.isLocked) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    ref.read(navBlockedProvider.notifier).set(true);

    try {
      await AuthRepository.instance.signInWithEmail(
        email: email,
        password: password,
      );
    } catch (e) {
      ref.read(navBlockedProvider.notifier).set(false);
      final attempts = state.failedAttempts + 1;
      if (attempts >= 5) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Too many failed attempts. Try again in 5 minutes.',
          failedAttempts: 0,
          lockedUntil: DateTime.now().add(const Duration(minutes: 5)),
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: _mapError(e.toString()),
          failedAttempts: attempts,
        );
      }
      return false;
    }

    try {
      // Check admin status only after the password succeeds so we never reveal who is an admin.
      final isAdmin = await AuthRepository.instance.isAdminAccount();
      if (isAdmin) {
        await AuthRepository.instance.signOut();
        ref.read(navBlockedProvider.notifier).set(false);
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'This email is registered as an administrator. Please use the Admin Portal.',
          failedAttempts: 0,
        );
        return false;
      }

      final profile = await ProfileRepository.instance.getMyProfile();

      if (profile == null) {
        await AuthRepository.instance.signOut();
        ref.read(navBlockedProvider.notifier).set(false);
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Account not found. Please complete registration first.',
          failedAttempts: 0,
        );
        return false;
      }

      if (!profile.isActive) {
        await AuthRepository.instance.signOut();
        ref.read(navBlockedProvider.notifier).set(false);
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Your account has been deactivated. Contact support.',
          failedAttempts: 0,
        );
        return false;
      }

      final meta = AuthRepository.instance.currentUser?.userMetadata;
      if (meta?['registration_complete'] != true) {
        try {
          await AuthRepository.instance.updateUser(
            data: {'registration_complete': true},
          );
        } catch (_) {}
      }

      ref.read(profileProvider.notifier).setProfile(profile);

      if (profile.is2FAEnabled) {
        ref.read(pendingTwoFactorEmailProvider.notifier).set(email);
      }

      state = state.copyWith(
        isLoading: false,
        clearError: true,
        failedAttempts: 0,
      );

      // Backup timer to unblock redirects if this screen closes before the reveal animation starts.
      Future.delayed(const Duration(seconds: 8), () {
        ref.read(navBlockedProvider.notifier).set(false);
      });
      return true;
    } catch (e) {
      ref.read(navBlockedProvider.notifier).set(false);
      await AuthRepository.instance.signOut();
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }

  void resetLockout() => state = const _LoginState();

  String _mapError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid') ||
        lower.contains('credentials') ||
        lower.contains('wrong') ||
        lower.contains('email') ||
        lower.contains('password')) {
      return 'Incorrect email or password';
    }
    if (lower.contains('deactivated') || lower.contains('disabled')) {
      return 'Your account has been deactivated — contact support';
    }
    return 'Incorrect email or password';
  }
}

final _loginControllerProvider =
    NotifierProvider<_LoginController, _LoginState>(_LoginController.new);

class StudentLoginScreen extends ConsumerStatefulWidget {
  const StudentLoginScreen({super.key});

  @override
  ConsumerState<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends ConsumerState<StudentLoginScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _buttonKey = GlobalKey();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  double _pullStartY = 0;
  double _pullCurrentY = 0;

  late final PageController _pageController;
  late final AnimationController _arrowController;
  late final Animation<double> _arrowAnim;
  late final ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    _scrollCtrl = ScrollController();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController();
    _arrowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
    _arrowAnim = Tween<double>(begin: 0, end: 6).animate(
      CurvedAnimation(parent: _arrowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _pageController.dispose();
    _arrowController.dispose();
    super.dispose();
  }

  // Jump to the bottom on each frame while the keyboard opens so the form stays visible above it.
  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      final kbHeight = MediaQuery.of(context).viewInsets.bottom;
      if (kbHeight > 0) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  Future<bool> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    // Show errors as floating toasts instead of inline text so the form layout never shifts.
    if (email.isEmpty || password.isEmpty) {
      if (!mounted) return false;
      AppToast.showError(
        context,
        email.isEmpty && password.isEmpty
            ? 'Please fill in your email and password'
            : email.isEmpty
            ? 'Please enter your email'
            : 'Please enter your password',
      );
      return false;
    }
    if (!email.contains('@')) {
      if (!mounted) return false;
      AppToast.showError(
        context,
        'Use your university email (e.g. name@tarumt.edu.my)',
      );
      return false;
    }

    FocusScope.of(context).unfocus();
    final success = await ref
        .read(_loginControllerProvider.notifier)
        .signIn(email: email, password: password);

    if (success && mounted) {
      // Wait 800ms for the button erase animation to finish before starting the circle reveal.
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) _triggerTransition();
      });
    }
    return success;
  }

  /// Preloads the home feed and then expands a circle reveal from the login button into the feed.
  /// Keeps redirects paused until the feed is ready so the frozen button text stays visible underneath.
  void _triggerTransition() {
    final box = _buttonKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) {
      ref.read(navBlockedProvider.notifier).set(false);
      return;
    }
    final center = box.localToGlobal(
      Offset(box.size.width / 2, box.size.height / 2),
    );

    // Start loading the feed now so _waitForFeedReady() sees it right away.
    final universityId = ref.read(profileProvider).profile?.universityId ?? '';
    if (universityId.isNotEmpty) {
      ref.read(feedProvider.notifier).load(universityId);
    }

    _waitForFeedReady(preWarmed: universityId.isNotEmpty).then((_) {
      if (!mounted) return;
      // Save the button center so the router knows where the circle reveal starts.
      ref.read(loginTransitionOriginProvider.notifier).set(center);
      ref.read(navBlockedProvider.notifier).set(false);
      // Clear the reveal center after the 2.5s transition so normal tab switches don't replay it.
      Future.delayed(const Duration(milliseconds: 2600), () {
        if (mounted) ref.read(loginTransitionOriginProvider.notifier).set(null);
      });
    });
  }

  /// Waits until the feed finishes loading, or gives up after 5 seconds.
  Future<void> _waitForFeedReady({required bool preWarmed}) {
    if (!preWarmed) return Future.value();

    final completer = Completer<void>();

    Future.delayed(const Duration(seconds: 5), () {
      if (!completer.isCompleted) completer.complete();
    });

    // Check every 50ms until loading starts and then finishes.
    bool seenLoading = false;
    Timer.periodic(const Duration(milliseconds: 50), (timer) {
      try {
        final isLoading = ref.read(feedProvider).isLoading;
        if (isLoading) {
          seenLoading = true;
        } else if (seenLoading) {
          timer.cancel();
          if (!completer.isCompleted) completer.complete();
        }
      } catch (_) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete();
      }
    });

    return completer.future;
  }

  void _goToRegister() {
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToLoginPage() {
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(_loginControllerProvider);
    final registrationLocked = ref.watch(registrationLockedProvider);
    final safeTop = MediaQuery.of(context).padding.top;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    // Position the headline using ~24% of the screen height so it stays consistent across devices.
    final double availableHeight =
        MediaQuery.of(context).size.height - safeTop - safeBottom;
    final headlinePad = (availableHeight * 0.242).clamp(140.0, 210.0);

    ref.listen<_LoginState>(_loginControllerProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final keyboardOpen = bottomInset > 0;

    return Scaffold(
      // Keep the background still when the keyboard opens; we scroll the form manually.
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.white,
      floatingActionButton: ref.watch(devToolsEnabledProvider)
          ? FloatingActionButton.small(
              heroTag: 'dev-panel',
              backgroundColor: AppColors.info,
              foregroundColor: AppColors.white,
              tooltip: 'Dev Console',
              onPressed: () => _showDevPanel(context, ref),
              child: const Text(
                'DEV',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: Listener(
        // Pull down at least 80px at the top of the login page to toggle the hidden dev panel.
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          _pullStartY = e.localPosition.dy;
          _pullCurrentY = e.localPosition.dy;
        },
        onPointerMove: (e) => _pullCurrentY = e.localPosition.dy,
        onPointerUp: (_) {
          if (_pullCurrentY - _pullStartY > 80 &&
              (_pageController.page ?? 0) < 0.5 &&
              (!_scrollCtrl.hasClients || _scrollCtrl.offset < 5)) {
            final wasEnabled = ref.read(devToolsEnabledProvider);
            ref.read(devToolsEnabledProvider.notifier).toggle();
            AppToast.showInfo(
              context,
              wasEnabled ? 'Dev mode disabled' : 'Dev mode enabled',
            );
          }
          _pullStartY = 0;
          _pullCurrentY = 0;
        },
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop &&
                (_pageController.page ?? 0) > 0.5 &&
                !registrationLocked) {
              _goToLoginPage();
            }
          },
          child: PageView(
            controller: _pageController,
            // Close the keyboard when swiping between login and registration.
            onPageChanged: (_) => FocusScope.of(context).unfocus(),
            // Lock swiping once registration passes the email step so users don't lose progress.
            physics: registrationLocked
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
            children: [
              Stack(
                children: [
                  const _ClubsoBackground(),

                  _buildFormPage(loginState, headlinePad, bottomInset),

                  // Move the mascot up faster than the scroll view as the keyboard opens.
                  ListenableBuilder(
                    listenable: _scrollCtrl,
                    builder: (_, _) {
                      final offset = _scrollCtrl.hasClients
                          ? _scrollCtrl.offset
                          : 0.0;
                      return Positioned(
                        left: 286,
                        top: (safeTop - 22) - offset * 1.5,
                        width: 70,
                        height: 732,
                        child: Image.asset(
                          'assets/mascot_waving.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      );
                    },
                  ),

                  if (!keyboardOpen)
                    Positioned(
                      left: 274,
                      top: 112,
                      child: GestureDetector(
                        onTap: _goToRegister,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Swipe left\nto register',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontFamily: 'Pretendard',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.black,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(width: 6),
                            AnimatedBuilder(
                              animation: _arrowAnim,
                              builder: (_, _) => Transform.translate(
                                offset: Offset(_arrowAnim.value, 0),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: AppColors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  if (ref.watch(devToolsEnabledProvider))
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: IconButton(
                          icon: const Icon(Icons.palette_outlined),
                          tooltip: 'UI Preview Catalog',
                          onPressed: () =>
                              context.pushNamed(RouteNames.uiCatalog),
                        ),
                      ),
                    ),
                ],
              ),

              // Registration page sits right beside login; the router takes over once sign-up finishes.
              RegistrationScreen(onExitToLogin: _goToLoginPage),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormPage(
    _LoginState loginState,
    double headlinePad,
    double bottomInset,
  ) {
    final theme = Theme.of(context);
    final safeTop = MediaQuery.of(context).padding.top;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final availableHeight =
        MediaQuery.of(context).size.height - safeTop - safeBottom;

    // Shrink the gap and minimum height as the keyboard rises (0 = closed, 1 = open at 300px+).
    final double t = (bottomInset / 300.0).clamp(0.0, 1.0);
    final double mascotGap = 106.0 + (52.0 - 106.0) * t;
    final double compactMinH = headlinePad + 396.0;
    final double minH = availableHeight + (compactMinH - availableHeight) * t;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.black, width: 0.5),
    );

    return SafeArea(
      child: SingleChildScrollView(
        controller: _scrollCtrl,
        physics: const ClampingScrollPhysics(),
        // Pad the bottom by the keyboard height so the fields scroll right above it.
        padding: EdgeInsets.only(left: 27, right: 26, bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: minH.clamp(0.0, double.infinity),
          ),
          child: IntrinsicHeight(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: headlinePad),

                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontFamily: 'Pretendard',
                        fontSize: 40,
                        fontWeight: FontWeight.w500,
                        color: AppColors.black,
                        height: 1.0,
                      ),
                      children: [
                        const TextSpan(text: 'Join the '),
                        TextSpan(
                          text: 'Fray',
                          style: TextStyle(color: AppColors.brand),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  Text(
                    'Less paperwork. More passion',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: AppColors.greyDark,
                      height: 1.75,
                    ),
                  ),

                  SizedBox(height: mascotGap),

                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enabled: !loginState.isLoading && !loginState.isLocked,
                    style: const TextStyle(
                      fontFamily: 'Pretendard',
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Email',
                      hintStyle: const TextStyle(color: Color(0xFFADB5BD)),
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
                      ),
                      border: inputBorder,
                      enabledBorder: inputBorder,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: AppColors.brand,
                          width: 1.5,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: AppColors.danger,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    enabled: !loginState.isLoading && !loginState.isLocked,
                    onFieldSubmitted: (_) => _submit(),
                    style: const TextStyle(
                      fontFamily: 'Pretendard',
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Password',
                      hintStyle: const TextStyle(color: Color(0xFFADB5BD)),
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
                      ),
                      border: inputBorder,
                      enabledBorder: inputBorder,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: AppColors.brand,
                          width: 1.5,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: AppColors.danger,
                          width: 1,
                        ),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.greyDark,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () =>
                          context.pushNamed(RouteNames.forgotPassword),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.greyDark,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 0,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          fontFamily: 'Pretendard',
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),

                  if (ref.watch(devToolsEnabledProvider)) ...[
                    const SizedBox(height: 4),
                    _DevQuickLoginList(
                      enabled: !loginState.isLoading && !loginState.isLocked,
                      onSelect: (email, password) async {
                        _emailCtrl.text = email;
                        _passwordCtrl.text = password;
                        await _submit();
                      },
                    ),
                  ],

                  const Spacer(),

                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 28),
                    child: PulseLoadingButton(
                      key: _buttonKey,
                      text: 'Log In',
                      successText: 'See you inside!',
                      failureText: 'Sign in failed',
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Rotated vertical "CLUBSO" watermark positioned along the left edge.
class _ClubsoBackground extends StatelessWidget {
  const _ClubsoBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: -312,
      top: 20,
      width: 123,
      height: 809,
      child: OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        alignment: Alignment.center,
        child: Transform.rotate(
          angle: math.pi / 2,
          child: Text(
            'CLUBSO',
            style: TextStyle(
              fontFamily: 'Pretendard',
              fontSize: 184,
              fontWeight: FontWeight.w100,
              color: AppColors.grey.withValues(alpha: 0.9),
              letterSpacing: 0,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

void _showDevPanel(BuildContext context, WidgetRef ref) {
  final state = ref.read(_loginControllerProvider);
  showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.developer_mode, color: AppColors.info),
                const SizedBox(width: 8),
                Text(
                  'Developer Console',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.info,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Debug build only — not visible in production',
              style: Theme.of(
                ctx,
              ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
            ),
            const Divider(height: 24),
            _DevRow(
              label: 'Failed attempts',
              value: '${state.failedAttempts} / 5',
            ),
            _DevRow(
              label: 'Lockout active',
              value: state.isLocked
                  ? 'YES — until ${state.lockedUntil!.toLocal().toString().substring(11, 19)}'
                  : 'No',
              valueColor: state.isLocked ? AppColors.danger : AppColors.success,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.lock_open, color: AppColors.info),
                label: const Text(
                  'Reset Lockout & Attempt Counter',
                  style: TextStyle(color: AppColors.info),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.info),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  ref.read(_loginControllerProvider.notifier).resetLockout();
                  Navigator.of(ctx).pop();
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _DevQuickLoginList extends StatelessWidget {
  const _DevQuickLoginList({required this.enabled, required this.onSelect});

  final bool enabled;
  final Future<void> Function(String email, String password) onSelect;

  static const _password = 'TestPassword123!';

  static const _accounts = [
    ('tane-wp23@student.tarc.edu.my', 'Tane (You)', 'Password123@'),
    ('choosh-jh24@student.tarc.edu.my', 'Choo Swee Hong', _password),
    ('adamh2-lm24@student.tarc.edu.my', 'Adam Harith', _password),
    ('hengck-pg24@student.tarc.edu.my', 'Heng Chee Keong', _password),
    ('gancw-lm24@student.tarc.edu.my', 'Gan Chee Wei', _password),
    ('wongjw-jh24@student.tarc.edu.my', 'Wong Jun Wei', _password),
    ('chinsh-lm24@student.tarc.edu.my', 'Chin Swee Hong', _password),
    ('laujh-wk24@student.tarc.edu.my', 'Lau Jia Hui', _password),
    ('nurula3-lm24@student.tarc.edu.my', 'Nurul Atiqah', _password),
    ('thirunavukarasu2-pk24@student.tarc.edu.my', 'Thirunavukarasu', _password),
    ('ashwin4-jh24@student.tarc.edu.my', 'Ashwin', _password),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _accounts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final (email, name, pw) = _accounts[index];
          return OutlinedButton.icon(
            onPressed: enabled ? () => onSelect(email, pw) : null,
            icon: Icon(
              index == 0 ? Icons.bolt : Icons.person_outline,
              size: 14,
              color: Colors.deepPurple,
            ),
            label: Text(
              name,
              style: const TextStyle(color: Colors.deepPurple, fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              side: const BorderSide(color: Colors.deepPurple),
              shape: const StadiumBorder(),
            ),
          );
        },
      ),
    );
  }
}

class _DevRow extends StatelessWidget {
  const _DevRow({required this.label, required this.value, this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
