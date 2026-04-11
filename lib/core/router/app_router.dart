/// GoRouter configuration for CLUBSO.
///
/// Defines the app's navigation structure for both mobile and admin.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:clubso/core/theme/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'route_names.dart';
import 'login_transition_provider.dart';
import 'package:clubso/core/controllers/governance_providers.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:clubso/core/constants/supabase_constants.dart';
// Deferred import for the entire admin dashboard module.
// This creates a separate JS chunk that is only downloaded when a user
// actually reaches the /admin route — i.e. after successful login.
// Unauthenticated users (who only see the Login screen) never pay
// the cost of downloading all admin widget code.
import 'package:clubso/features/admin/dashboard/screens/dashboard_shell.dart'
    deferred as admin_shell;
import 'package:clubso/features/shared/auth/screens/maintenance_screen.dart';
import 'package:clubso/features/shared/auth/screens/student_login_screen.dart';
import 'package:clubso/features/shared/auth/screens/registration_screen.dart';
import 'package:clubso/features/shared/auth/screens/forgot_password_screen.dart';
import 'package:clubso/features/shared/auth/providers/auth_providers.dart';
import 'package:clubso/features/shared/auth/screens/two_factor_screen.dart';
import 'package:clubso/features/mobile/profile/providers/profile_provider.dart';

// Mobile - Social
import 'package:clubso/features/mobile/social/screens/feed_screen.dart';
import 'package:clubso/features/mobile/social/screens/create_post_screen.dart';
import 'package:clubso/features/mobile/social/screens/moment_bucket_screen.dart';
import 'package:clubso/features/mobile/social/screens/comment_moderation_screen.dart';

// Mobile - Club
import 'package:clubso/features/mobile/ai_assistant/screens/leader_assistant_screen.dart';
import 'package:clubso/features/mobile/club/screens/discover_screen.dart';
import 'package:clubso/features/mobile/club/screens/discover_search_screen.dart';
import 'package:clubso/features/mobile/club/screens/club_detail_screen.dart';
import 'package:clubso/features/mobile/club/screens/club_apply_screen.dart';
import 'package:clubso/features/mobile/club/screens/club_members_screen.dart';
import 'package:clubso/features/mobile/club/screens/club_dashboard_screen.dart';
import 'package:clubso/features/mobile/club/screens/club_documents_screen.dart';
import 'package:clubso/features/mobile/club/screens/my_clubs_screen.dart';
import 'package:clubso/features/mobile/club/screens/my_applications_screen.dart';
import 'package:clubso/features/mobile/club/screens/leader_applications_screen.dart';
import 'package:clubso/features/mobile/club/screens/leadership_transfer_screen.dart';

// Mobile - Event
import 'package:clubso/features/mobile/event/models/event_model.dart';
import 'package:clubso/features/mobile/event/screens/event_detail_screen.dart';
import 'package:clubso/features/mobile/event/screens/create_event_screen.dart';
import 'package:clubso/features/mobile/event/screens/check_in_scanner_screen.dart';
import 'package:clubso/features/mobile/event/screens/event_registrations_screen.dart';
import 'package:clubso/features/mobile/event/screens/presence_marking_screen.dart';
import 'package:clubso/features/mobile/event/screens/my_events_screen.dart';
import 'package:clubso/features/mobile/event/screens/club_events_screen.dart';
import 'package:clubso/features/mobile/event/screens/venue_timetable_screen.dart';

// Mobile - Profile
import 'package:clubso/features/mobile/profile/screens/profile_screen.dart';
import 'package:clubso/features/mobile/profile/screens/edit_profile_screen.dart';
import 'package:clubso/features/mobile/profile/screens/settings_screen.dart';
import 'package:clubso/features/mobile/profile/screens/digital_id_screen.dart';
import 'package:clubso/features/mobile/profile/screens/change_password_screen.dart';
import 'package:clubso/features/mobile/profile/screens/notification_preferences_screen.dart';
import 'package:clubso/features/mobile/profile/screens/participation_summary_screen.dart';
import 'package:clubso/features/mobile/profile/screens/public_profile_screen.dart';

// Mobile - Badges
import 'package:clubso/features/mobile/badges/screens/my_badges_screen.dart';

// Mobile - Notifications
import 'package:clubso/features/mobile/notification/screens/notification_center_screen.dart';
import 'package:clubso/features/mobile/notification/providers/notification_providers.dart';
import 'package:clubso/features/mobile/notification/repositories/notification_repository.dart';
import 'package:clubso/features/mobile/notification/models/notification_model.dart'
    as mobile_notification;
import 'package:clubso/core/widgets/app_toast.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Mobile - AI Assistant
import 'package:clubso/features/mobile/ai_assistant/screens/role_aware_ai_screen.dart';

// Mobile - Timetable
import 'package:clubso/features/mobile/timetable/screens/screens.dart';

// UI Catalog (debug only)
import 'package:clubso/features/ui_catalog/ui_catalog_screen.dart';

// Admin
import 'package:clubso/features/admin/analytics/screens/club_health_screen.dart';
import 'package:clubso/features/admin/analytics/screens/admin_club_action_screen.dart';
import 'package:clubso/features/shared/auth/screens/login_screen.dart';
import 'package:clubso/features/shared/auth/screens/admin_otp_screen.dart';
import 'package:clubso/features/shared/splash/app_splash_screen.dart';

// ============================================================
// Auth refresh notifier — triggers GoRouter re-evaluation when
// the user's sign-in state changes (login / logout).
// ============================================================

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  /// Called by the router provider when Riverpod state changes
  /// (navBlockedProvider or pendingTwoFactorEmailProvider) so that
  /// GoRouter re-evaluates the redirect.
  void notify() => notifyListeners();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Returns whether a logged-out mobile user may remain on [path].
///
/// Any other path is redirected to `/login`.
bool canStayLoggedOutOnMobilePath({
  required String path,
  required bool isMaintenancePath,
}) {
  return path == RoutePaths.login ||
      path == RoutePaths.forgotPassword ||
      path == RoutePaths.uiCatalog ||
      isMaintenancePath;
}

// ============================================================
// Router provider
// ============================================================

/// The main router provider.
final routerProvider = Provider<GoRouter>((ref) {
  // Use a broadcast StreamController so the router can be created BEFORE
  // Supabase initializes (cold start). The real auth stream is piped in
  // once supabaseReadyProvider flips to true (set by AppSplashScreen).
  final authProxy = StreamController<dynamic>.broadcast();
  StreamSubscription<dynamic>? authSub;

  void connectAuthStream() {
    authSub?.cancel();
    final authRepo = ref.read(authRepositoryProvider);
    authSub = authRepo.authStateChanges.listen(authProxy.add);
  }

  if (SupabaseService.isInitialized) {
    // Hot-restart or re-init path — Supabase already ready.
    connectAuthStream();
  } else {
    ref.listen<bool>(supabaseReadyProvider, (_, isReady) {
      if (isReady) connectAuthStream();
    });
  }

  final notifier = _AuthRefreshNotifier(authProxy.stream);
  ref.onDispose(() {
    authSub?.cancel();
    notifier.dispose();
    authProxy.close();
  });

  // Trigger GoRouter refresh when nav-gate providers change so the redirect
  // re-evaluates after the post-login async checks complete.
  ref.listen(navBlockedProvider, (_, _) => notifier.notify());
  ref.listen(pendingTwoFactorEmailProvider, (_, _) => notifier.notify());

  // Re-evaluate when the profile loads or clears. Without this, the router
  // evaluates on cold start / session restore BEFORE profileProvider has
  // finished its async load, which causes registered users to be redirected
  // to /register because profileComplete reads as false (profile still null).
  ref.listen<ProfileState>(profileProvider, (prev, next) {
    // Only notify the router when profile availability changes (null ↔ loaded).
    // Profile *updates* (non-null → non-null) don't affect routing decisions
    // and must not trigger a refresh — GoRouter would re-confirm the current
    // route (e.g. /profile/edit) and re-push it on top of an ongoing pop.
    final wasLoaded = prev?.profile != null;
    final isLoaded = next.profile != null;
    if (wasLoaded != isLoaded) notifier.notify();
  });

  // Keep governance Realtime active for both mobile and web so emergency
  // redirects react immediately without requiring app restart/navigation.
  ref.watch(governanceServiceProvider);
  ref.listen(systemStatusProvider, (previous, next) => notifier.notify());

  return GoRouter(
    initialLocation: RoutePaths.splash,
    // PERF: Disabled — was generating thousands of log lines per session.
    debugLogDiagnostics: false,
    refreshListenable: notifier,

    // ──────────────────────────────────────────────────────
    // Global redirect
    // ──────────────────────────────────────────────────────
    redirect: (context, state) {
      final path = state.matchedLocation;

      // Always allow the splash route through — it bootstraps the app.
      if (path == RoutePaths.splash) return null;

      final isAdminRoute = path.startsWith('/admin');
      final isMaintenancePath = path == RoutePaths.maintenance;
      final isAuthPath =
          path == RoutePaths.login ||
          path == RoutePaths.register ||
          path == RoutePaths.verifyOtp ||
          path == RoutePaths.forgotPassword ||
          path == RoutePaths.uiCatalog;

      // Emergency kill-switch — admins are immune
      final systemStatus = ref.read(governanceServiceProvider).currentStatus;
      if (systemStatus.isEmergency && !isAdminRoute && !isMaintenancePath) {
        return RoutePaths.maintenance;
      }
      if (!systemStatus.isEmergency && isMaintenancePath) {
        return RoutePaths.home;
      }

      // ── Web (Admin) Platform Routing ────────────────────────────────────
      if (kIsWeb) {
        // Hold off while the login controller is performing async post-login
        // checks (role verification, sign-out of non-admins). Without this
        // gate, the router fires as soon as signInWithPassword creates a
        // session — before AuthGuard can check the role — and redirects any
        // authenticated user (including non-admins) straight to the dashboard.
        if (ref.read(navBlockedProvider)) return null;

        // Admin 2FA gate — password auth succeeded, OTP not yet verified.
        // pendingEmail is set before the password session is revoked, so the
        // router always sees it on the auth-stream event that follows sign-out.
        final pendingEmail = ref.read(pendingTwoFactorEmailProvider);
        final isAdminOtpPath = path == RoutePaths.adminVerifyOtp;
        if (pendingEmail != null) {
          return isAdminOtpPath ? null : RoutePaths.adminVerifyOtp;
        }

        final isLoggedIn =
            SupabaseService.isInitialized &&
            SupabaseService.currentUser != null;
        final isLoginPath =
            path == RoutePaths.login || path == RoutePaths.adminLogin;

        // Unauthenticated → admin login page (adminVerifyOtp handled above)
        if (!isLoggedIn &&
            !isLoginPath &&
            !isAdminOtpPath &&
            !isMaintenancePath) {
          return RoutePaths.adminLogin;
        }
        // Authenticated on non-admin route → dashboard
        if (isLoggedIn && !isAdminRoute && !isMaintenancePath) {
          return RoutePaths.adminDashboard;
        }
        // Already on login page while authenticated → dashboard
        if (isLoggedIn && isLoginPath) {
          return RoutePaths.adminDashboard;
        }
        return null;
      }

      // Mobile: block admin routes
      if (isAdminRoute) {
        return RoutePaths.home;
      }

      // Auth enforcement (mobile only — admin auth handled separately)
      if (!kIsWeb) {
        // While the login controller is performing async post-login checks
        // (profile load, isActive, is2FAEnabled), we must not redirect.
        if (ref.read(navBlockedProvider)) return null;

        final pendingEmail = ref.read(pendingTwoFactorEmailProvider);
        final isVerifyOtpPath = path == RoutePaths.verifyOtp;

        // 2FA gate: user has signed in with password but must verify OTP.
        if (pendingEmail != null) {
          return isVerifyOtpPath ? null : RoutePaths.verifyOtp;
        }

        // Normal auth gate — read live from Supabase (not the cached provider)
        // so that signOut() is reflected immediately without a stale cache hit.
        final isLoggedIn = SupabaseService.isAuthenticated;
        if (!isLoggedIn) {
          final canStayLoggedOut = canStayLoggedOutOnMobilePath(
            path: path,
            isMaintenancePath: isMaintenancePath,
          );
          if (!canStayLoggedOut) return RoutePaths.login;
        }

        if (isLoggedIn) {
          // Don't evaluate the registration guard while profileProvider is still
          // performing its initial async fetch. Seeded/test accounts lack the
          // registration_complete metadata flag, so the only reliable check is
          // profileComplete — but that requires the profile to have loaded first.
          // Without this guard those accounts flash /register on every cold
          // start. The profileProvider listener (above) re-triggers this redirect
          // as soon as isLoading flips to false.
          final profileState = ref.read(profileProvider);
          if (profileState.isLoading && profileState.profile == null) {
            return null;
          }

          // Registration is complete if the metadata flag is set OR the profile
          // already has a student record (fallback for accounts created before
          // the wizard was implemented).
          final meta = SupabaseService.currentUser?.userMetadata;
          final metaComplete = meta?['registration_complete'] == true;
          final profileComplete =
              ref.read(profileProvider).profile?.universityId.isNotEmpty ==
              true;
          final isRegistered = metaComplete || profileComplete;

          // Incomplete registration — send to /register (unless already there).
          if (!isRegistered &&
              path != RoutePaths.register &&
              !isMaintenancePath) {
            return RoutePaths.register;
          }

          // Fully registered — don't stay on auth or verify-otp pages.
          if (isRegistered && (isAuthPath || isVerifyOtpPath)) {
            return RoutePaths.home;
          }
        }
      }

      return null;
    },

    errorBuilder: (context, state) => _ErrorScreen(error: state.error),

    routes: [
      // ============================================================
      // Splash / Bootstrap Route
      // ============================================================
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const AppSplashScreen(),
      ),

      // ======================================================
      // System Route
      // ======================================================
      GoRoute(
        path: RoutePaths.maintenance,
        name: RouteNames.maintenance,
        builder: (context, state) {
          final systemStatus = ref
              .read(governanceServiceProvider)
              .currentStatus;
          return MaintenanceScreen(
            reason: systemStatus.reason,
            emergencyType: systemStatus.emergencyType,
          );
        },
      ),

      // ======================================================
      // Auth Routes
      // ======================================================
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const StudentLoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        name: RouteNames.register,
        // Slide from right so the gesture-driven swipe on the login screen
        // flows seamlessly into the route transition.
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const RegistrationScreen(),
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              SlideTransition(
                position: animation.drive(
                  Tween(
                    begin: const Offset(1.0, 0.0),
                    end: Offset.zero,
                  ).chain(CurveTween(curve: Curves.easeOutCubic)),
                ),
                child: child,
              ),
        ),
      ),
      GoRoute(
        path: RoutePaths.verifyOtp,
        name: RouteNames.verifyOtp,
        builder: (context, state) {
          final email = ref.read(pendingTwoFactorEmailProvider) ?? '';
          return TwoFactorScreen(email: email);
        },
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.uiCatalog,
        name: RouteNames.uiCatalog,
        builder: (context, state) => const UiCatalogScreen(),
      ),

      // ======================================================
      // Mobile App Routes — Shell with Bottom Navigation
      // ======================================================
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) {
          final origin = ref.read(loginTransitionOriginProvider);
          if (origin == null) {
            return NoTransitionPage(
              key: state.pageKey,
              child: _MobileShell(navigationShell: navigationShell),
            );
          }
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: _MobileShell(navigationShell: navigationShell),
            transitionDuration: const Duration(milliseconds: 2500),
            reverseTransitionDuration: Duration.zero,
            transitionsBuilder: (context, animation, _, child) {
              final size = MediaQuery.of(context).size;
              final dx = math.max(origin.dx, size.width - origin.dx);
              final dy = math.max(origin.dy, size.height - origin.dy);
              final maxRadius = math.sqrt(dx * dx + dy * dy);
              final curvedAnim = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              );
              return AnimatedBuilder(
                animation: curvedAnim,
                builder: (_, animatedChild) {
                  final radius = math.max(
                    Tween<double>(
                      begin: 80.0,
                      end: maxRadius * 2.5,
                    ).evaluate(curvedAnim),
                    0.1,
                  );
                  return ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (_) =>
                        RadialGradient(
                          colors: const [
                            Colors.black,
                            Colors.black,
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.5, 1.0],
                        ).createShader(
                          Rect.fromCircle(center: origin, radius: radius),
                        ),
                    child: animatedChild!,
                  );
                },
                child: child,
              );
            },
          );
        },
        branches: [
          // ── Feed Tab ──────────────────────────────────────
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.feed,
                builder: (context, state) => const FeedScreen(),
              ),
            ],
          ),

          // ── Discover Tab ──────────────────────────────────
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.discover,
                name: RouteNames.discover,
                builder: (context, state) => const DiscoverScreen(),
              ),
            ],
          ),

          // ── Profile Tab ───────────────────────────────────
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                name: RouteNames.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ======================================================
      // Discover Search (top-level — no shell/nav bar)
      // ======================================================
      GoRoute(
        path: RoutePaths.discoverSearch,
        name: RouteNames.discoverSearch,
        builder: (context, state) => const DiscoverSearchScreen(),
      ),

      // ======================================================
      // Profile Sub-routes (top-level — no shell/nav bar)
      // ======================================================
      GoRoute(
        path: RoutePaths.editProfile,
        name: RouteNames.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RoutePaths.settings,
        name: RouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: RoutePaths.myBadges,
        name: RouteNames.myBadges,
        builder: (context, state) {
          final profileId = ref.read(profileProvider).profile?.profileId ?? '';
          return MyBadgesScreen(profileId: profileId);
        },
      ),
      GoRoute(
        path: RoutePaths.digitalId,
        name: RouteNames.digitalId,
        builder: (context, state) => const DigitalIdScreen(),
      ),
      GoRoute(
        path: RoutePaths.changePassword,
        name: RouteNames.changePassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.notificationPrefs,
        name: RouteNames.notificationPrefs,
        builder: (context, state) => const NotificationPreferencesScreen(),
      ),
      GoRoute(
        path: RoutePaths.participationSummary,
        name: RouteNames.participationSummary,
        builder: (context, state) => const ParticipationSummaryScreen(),
      ),

      // ======================================================
      // Public Profile (view another student)
      // ======================================================
      GoRoute(
        path: RoutePaths.publicProfile,
        name: RouteNames.publicProfile,
        builder: (context, state) {
          final profileId = state.pathParameters['id']!;
          return PublicProfileScreen(profileId: profileId);
        },
      ),

      // ======================================================
      // Notifications
      // ======================================================
      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (context, state) {
          final profileId = ref.read(profileProvider).profile?.profileId ?? '';
          return NotificationCenterScreen(profileId: profileId);
        },
      ),

      // ======================================================
      // AI Assistant
      // ======================================================
      GoRoute(
        path: RoutePaths.aiAssistant,
        name: RouteNames.aiAssistant,
        builder: (context, state) => const RoleAwareAiScreen(),
      ),

      // ======================================================
      // Timetable
      // ======================================================
      GoRoute(
        path: RoutePaths.timetable,
        name: RouteNames.timetable,
        builder: (context, state) => const TimetableScreen(),
      ),
      GoRoute(
        path: RoutePaths.timetableImport,
        name: RouteNames.timetableImport,
        builder: (context, state) => const TimetableWebViewScreen(),
      ),

      // ======================================================
      // My Lists
      // ======================================================
      GoRoute(
        path: RoutePaths.myClubs,
        name: RouteNames.myClubs,
        builder: (context, state) => const MyClubsScreen(),
      ),
      GoRoute(
        path: RoutePaths.myApplications,
        name: RouteNames.myApplications,
        builder: (context, state) => const MyApplicationsScreen(),
      ),
      GoRoute(
        path: RoutePaths.myEvents,
        name: RouteNames.myEvents,
        builder: (context, state) => const MyEventsScreen(),
      ),

      // ======================================================
      // Club Routes
      // ======================================================
      GoRoute(
        path: RoutePaths.clubDetail,
        name: RouteNames.clubDetail,
        builder: (context, state) {
          final clubId = state.pathParameters['id']!;
          return ClubDetailScreen(clubId: clubId);
        },
        routes: [
          GoRoute(
            path: 'apply',
            name: RouteNames.clubApply,
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return ClubApplyScreen(clubId: clubId);
            },
          ),
          GoRoute(
            path: 'members',
            name: RouteNames.clubMembers,
            pageBuilder: (context, state) {
              final clubId = state.pathParameters['id']!;
              final child = ClubMembersScreen(clubId: clubId);
              if (state.extra == kSwipeFromLeft) {
                return _slideFromLeftPage(key: state.pageKey, child: child);
              }
              return MaterialPage(key: state.pageKey, child: child);
            },
          ),
          GoRoute(
            path: 'dashboard',
            name: RouteNames.clubDashboard,
            pageBuilder: (context, state) {
              final clubId = state.pathParameters['id']!;
              final child = ClubDashboardScreen(clubId: clubId);
              if (state.extra == kSwipeFromLeft) {
                return _slideFromLeftPage(key: state.pageKey, child: child);
              }
              return MaterialPage(key: state.pageKey, child: child);
            },
          ),
          GoRoute(
            path: 'documents',
            name: RouteNames.clubDocuments,
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return ClubDocumentsScreen(clubId: clubId);
            },
          ),
          GoRoute(
            path: 'assistant',
            name: RouteNames.leaderAssistant,
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return LeaderAssistantScreen(clubId: clubId);
            },
          ),
          GoRoute(
            path: 'applications',
            name: RouteNames.leaderApplications,
            pageBuilder: (context, state) {
              final clubId = state.pathParameters['id']!;
              final child = LeaderApplicationsScreen(clubId: clubId);
              if (state.extra == kSwipeFromLeft) {
                return _slideFromLeftPage(key: state.pageKey, child: child);
              }
              return MaterialPage(key: state.pageKey, child: child);
            },
          ),
          GoRoute(
            path: 'transfer',
            name: RouteNames.leadershipTransfer,
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return LeadershipTransferScreen(clubId: clubId);
            },
          ),
          GoRoute(
            path: 'moderation',
            name: RouteNames.commentModeration,
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return CommentModerationScreen(clubId: clubId);
            },
          ),
          GoRoute(
            path: 'events',
            name: RouteNames.clubEvents,
            pageBuilder: (context, state) {
              final clubId = state.pathParameters['id']!;
              final child = ClubEventsScreen(clubId: clubId);
              if (state.extra == kSwipeFromLeft) {
                return _slideFromLeftPage(key: state.pageKey, child: child);
              }
              return MaterialPage(key: state.pageKey, child: child);
            },
          ),
        ],
      ),

      // ======================================================
      // Event Routes
      // Must declare /event/create BEFORE /event/:id to avoid
      // the literal 'create' being matched as an id.
      // ======================================================
      GoRoute(
        path: RoutePaths.createEvent,
        name: RouteNames.createEvent,
        pageBuilder: (context, state) {
          final clubId = state.uri.queryParameters['clubId'] ?? '';
          final templateEvent = state.extra is EventModel
              ? state.extra as EventModel
              : null;
          final child = CreateEventScreen(
            clubId: clubId,
            templateEvent: templateEvent,
          );
          if (state.extra == kSwipeFromLeft) {
            return _slideFromLeftPage(key: state.pageKey, child: child);
          }
          return MaterialPage(key: state.pageKey, child: child);
        },
      ),
      GoRoute(
        path: RoutePaths.venueTimetable,
        name: RouteNames.venueTimetable,
        builder: (context, state) => const VenueTimetableScreen(),
      ),
      GoRoute(
        path: RoutePaths.eventDetail,
        name: RouteNames.eventDetail,
        builder: (context, state) {
          final eventId = state.pathParameters['id']!;
          return EventDetailScreen(eventId: eventId);
        },
        routes: [
          GoRoute(
            path: 'check-in',
            name: RouteNames.eventCheckIn,
            builder: (context, state) {
              final eventId = state.pathParameters['id']!;
              return CheckInScannerScreen(eventId: eventId);
            },
          ),
          GoRoute(
            path: 'registrations',
            name: RouteNames.eventRegistrations,
            builder: (context, state) {
              final eventId = state.pathParameters['id']!;
              return EventRegistrationsScreen(eventId: eventId);
            },
          ),
          GoRoute(
            path: 'presence',
            name: RouteNames.presenceMarking,
            builder: (context, state) {
              final eventId = state.pathParameters['id']!;
              return PresenceMarkingScreen(eventId: eventId);
            },
          ),
          GoRoute(
            path: 'moments',
            name: RouteNames.momentBucket,
            builder: (context, state) {
              final eventId = state.pathParameters['id']!;
              final extra = state.extra as Map<String, dynamic>?;
              return MomentBucketScreen(
                eventId: eventId,
                eventTitle: state.uri.queryParameters['title'] ?? '',
                profileId: ref.read(profileProvider).profile?.profileId ?? '',
                isLeader: extra?['isLeader'] as bool? ?? false,
                isAttended: extra?['isAttended'] as bool? ?? false,
                eventStartTime: extra?['eventStartTime'] != null
                    ? DateTime.parse(extra!['eventStartTime'] as String)
                    : DateTime.now().subtract(const Duration(hours: 1)),
                eventEndTime: extra?['eventEndTime'] != null
                    ? DateTime.parse(extra!['eventEndTime'] as String)
                    : DateTime.now(),
              );
            },
          ),
        ],
      ),

      // ======================================================
      // Social Routes
      // Must declare /post/create BEFORE /post/:id.
      // ======================================================
      GoRoute(
        path: RoutePaths.createPost,
        name: RouteNames.createPost,
        pageBuilder: (context, state) {
          final params = state.uri.queryParameters;
          final clubId = params['clubId'] ?? '';
          final profile = ref.read(profileProvider).profile;
          final profileId = profile?.profileId ?? '';
          final universityId = profile?.universityId ?? '';
          final child = CreatePostScreen(
            clubId: clubId,
            profileId: profileId,
            universityId: universityId,
          );
          if (state.extra == kSwipeFromLeft) {
            return _slideFromLeftPage(key: state.pageKey, child: child);
          }
          return MaterialPage(key: state.pageKey, child: child);
        },
      ),
      // ============================================================
      // Admin Routes — Deferred Loading
      // ============================================================

      // Admin Login (top-level so DashboardShell doesn't wrap it)
      GoRoute(
        path: RoutePaths.adminLogin,
        name: RouteNames.adminLogin,
        builder: (context, state) => const LoginScreen(),
      ),

      // Admin OTP — 2FA screen presented after successful password auth.
      // Top-level so it is accessible while isLoggedIn=false (password session
      // has been revoked; OTP verification creates a new session).
      GoRoute(
        path: RoutePaths.adminVerifyOtp,
        name: RouteNames.adminVerifyOtp,
        builder: (context, state) {
          final email = ref.read(pendingTwoFactorEmailProvider) ?? '';
          return AdminOtpScreen(email: email);
        },
      ),

      GoRoute(
        path: RoutePaths.adminDashboard,
        name: RouteNames.adminDashboard,

        // PERF: Deferred loading — the admin JS chunk is only downloaded
        // when a user actually reaches this route (post-login).
        builder: (context, state) {
          return FutureBuilder<void>(
            future: admin_shell.loadLibrary(),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const _AdminLoadingScreen();
              }
              if (snapshot.hasError) {
                return _ErrorScreen(
                  error: Exception(
                    'Failed to load admin module: ${snapshot.error}',
                  ),
                );
              }
              return admin_shell.DashboardShell();
            },
          );
        },
        routes: [
          GoRoute(
            path: 'clubs',
            name: RouteNames.adminClubs,
            builder: (context, state) =>
                const _PlaceholderScreen(title: 'Admin: Clubs'),
          ),
          GoRoute(
            path: 'events',
            name: RouteNames.adminEvents,
            builder: (context, state) =>
                const _PlaceholderScreen(title: 'Admin: Events'),
          ),
          GoRoute(
            path: 'users',
            name: RouteNames.adminUsers,
            builder: (context, state) =>
                const _PlaceholderScreen(title: 'Admin: Users'),
          ),
          GoRoute(
            path: 'health',
            name: RouteNames.adminHealth,
            builder: (context, state) => const ClubHealthScreen(),
            routes: [
              GoRoute(
                path: ':id',
                name: RouteNames.adminClubAction,
                builder: (context, state) {
                  final clubId = state.pathParameters['id'] ?? '';
                  return AdminClubActionScreen(clubId: clubId);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

// ============================================================
// Admin Deferred Loading Screen
// ============================================================

/// Shown briefly while the admin JS chunk downloads (post-login).
/// Typically 0.5–1.5s on a fast connection.
class _AdminLoadingScreen extends StatelessWidget {
  const _AdminLoadingScreen();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: scheme.primary),
            const SizedBox(height: 16),
            Text(
              'Loading Admin Dashboard...',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Transition helpers
// ============================================================

/// Returns a [CustomTransitionPage] that slides in from the left — used when
/// the user navigates via the Leader Quick Actions swipe gesture so the page
/// motion follows the rightward finger direction.
CustomTransitionPage<void> _slideFromLeftPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position:
            Tween<Offset>(
              begin: const Offset(-1.0, 0.0),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
        child: child,
      );
    },
  );
}

// ============================================================
// Mobile Shell with Bottom Navigation
// ============================================================

class _MobileShell extends ConsumerStatefulWidget {
  const _MobileShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<_MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends ConsumerState<_MobileShell> {
  final _bodyKey = GlobalKey();
  bool _isBackgroundDark = false;
  Timer? _debounceTimer;
  int _lastIndex = 0;
  RealtimeChannel? _notificationRecipientChannel;
  DateTime _lastNotificationToastAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _lastIndex = widget.navigationShell.currentIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load notifications and check event reminders on app start.
      final profile = ref.read(profileProvider).profile;
      if (profile != null) {
        ref.read(notificationsProvider.notifier).load(profile.profileId);
        NotificationRepository.instance.checkAndSendEventReminders(
          profile.profileId,
        );
        _startNotificationRealtime(profile.profileId);
      }
      // Initial brightness sample once content has rendered.
      _sampleBrightness();
    });
  }

  @override
  void didUpdateWidget(_MobileShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIndex = widget.navigationShell.currentIndex;
    if (newIndex != _lastIndex) {
      _lastIndex = newIndex;
      // Delay slightly so the new tab's content has time to render.
      Future.delayed(const Duration(milliseconds: 300), _sampleBrightness);
    }
  }

  @override
  void dispose() {
    _notificationRecipientChannel?.unsubscribe();
    _notificationRecipientChannel = null;
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _startNotificationRealtime(String profileId) {
    _notificationRecipientChannel?.unsubscribe();
    _notificationRecipientChannel = SupabaseService.client
        .channel('mobile_notification_recipient_$profileId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: Tables.notificationRecipient,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'profile_id',
            value: profileId,
          ),
          callback: (_) => _onNotificationInserted(profileId),
        )
        .subscribe();
  }

  Future<void> _onNotificationInserted(String profileId) async {
    // Refresh notification center/badge state whenever DB inserts a recipient.
    await ref.read(notificationsProvider.notifier).load(profileId);

    // Avoid toast spam when multiple rows are inserted quickly.
    final now = DateTime.now();
    if (now.difference(_lastNotificationToastAt).inMilliseconds < 1200) return;
    _lastNotificationToastAt = now;

    if (!mounted) return;
    try {
      final notifications = await NotificationRepository.instance
          .getNotifications(profileId);
      if (notifications.isEmpty || !mounted) return;
      final latest = notifications.first;
      final icon = _typePrefix(latest.type);
      AppToast.showInfo(context, '$icon ${latest.title}');
    } catch (_) {
      if (mounted) {
        AppToast.showInfo(context, 'You have a new notification');
      }
    }
  }

  String _typePrefix(mobile_notification.NotificationType type) {
    return switch (type) {
      mobile_notification.NotificationType.eventReminder => 'Reminder',
      mobile_notification.NotificationType.eventCancelled => 'Cancelled',
      mobile_notification.NotificationType.eventDelayed => 'Delayed',
      mobile_notification.NotificationType.applicationApproved => 'Approved',
      mobile_notification.NotificationType.applicationRejected => 'Update',
      mobile_notification.NotificationType.waitlistPromotion => 'Waitlist',
      mobile_notification.NotificationType.badgeEarned => 'Badge',
      mobile_notification.NotificationType.announcementPosted => 'Announcement',
      mobile_notification.NotificationType.emergencyAlert => 'Emergency',
      mobile_notification.NotificationType.checkInConfirmed => 'Check-in',
      mobile_notification.NotificationType.memberSuspended => 'Membership',
      mobile_notification.NotificationType.memberBanned => 'Membership',
      mobile_notification.NotificationType.leadershipTransferRequested =>
        'Leadership',
    };
  }

  void _onScrollEnd() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(
      const Duration(milliseconds: 250),
      _sampleBrightness,
    );
  }

  Future<void> _sampleBrightness() async {
    if (!mounted) return;
    final ro = _bodyKey.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary) return;
    try {
      // Very low pixel ratio keeps capture fast (~31×67 px on a typical phone).
      final image = await ro.toImage(pixelRatio: 0.08);
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      image.dispose();
      if (byteData == null || !mounted) return;

      final bytes = byteData.buffer.asUint8List();
      final w = image.width;
      final h = image.height;
      if (w == 0 || h == 0) return;

      // Sample the bottom 25 % of the screen — where the nav bar hovers.
      final startRow = (h * 0.75).toInt().clamp(0, h - 1);
      var luma = 0.0;
      var n = 0;
      for (var y = startRow; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final o = (y * w + x) * 4;
          luma +=
              (0.299 * bytes[o] + 0.587 * bytes[o + 1] + 0.114 * bytes[o + 2]) /
              255;
          n++;
        }
      }
      final dark = n > 0 && (luma / n) < 0.5;
      if (mounted && dark != _isBackgroundDark) {
        setState(() => _isBackgroundDark = dark);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    // Re-load whenever the signed-in profile changes (e.g. after login).
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (next.profile != null &&
          prev?.profile?.profileId != next.profile?.profileId) {
        ref.read(notificationsProvider.notifier).load(next.profile!.profileId);
        NotificationRepository.instance.checkAndSendEventReminders(
          next.profile!.profileId,
        );
        _startNotificationRealtime(next.profile!.profileId);
      } else if (next.profile == null && prev?.profile != null) {
        _notificationRecipientChannel?.unsubscribe();
        _notificationRecipientChannel = null;
      }
    });

    final safeBottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      body: RepaintBoundary(
        key: _bodyKey,
        child: NotificationListener<ScrollEndNotification>(
          onNotification: (_) {
            _onScrollEnd();
            return false;
          },
          child: widget.navigationShell,
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(28, 0, 28, safeBottom),
        child: _GlassNavPill(
          currentIndex: widget.navigationShell.currentIndex,
          isDark: _isBackgroundDark,
          onTap: (index) => widget.navigationShell.goBranch(
            index,
            initialLocation: index == widget.navigationShell.currentIndex,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Glass Pill Navigation Bar
// ============================================================

class _GlassNavPill extends StatelessWidget {
  const _GlassNavPill({
    required this.currentIndex,
    required this.onTap,
    required this.isDark,
  });

  final int currentIndex;
  final void Function(int) onTap;
  final bool isDark;

  static const _icons = [
    (Icons.home_outlined, Icons.home_rounded),
    (Icons.explore_outlined, Icons.explore_rounded),
    (Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    // t = 0 → bright background (white bar, dark icons)
    // t = 1 → dark background  (grey bar,  white icons)
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: isDark ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      builder: (context, t, _) {
        final barColor = Color.lerp(
          Colors.white.withValues(alpha: 0.72),
          const Color(0xFF9E9E9E).withValues(alpha: 0.40),
          t,
        )!;
        final inactiveColor = Color.lerp(
          AppColors.black.withValues(alpha: 0.70),
          AppColors.white,
          t,
        )!;
        final borderColor = Color.lerp(
          Colors.black.withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0.35),
          t,
        )!;

        return ClipRRect(
          borderRadius: BorderRadius.circular(100),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: barColor,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: borderColor, width: 0.8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(_icons.length, (i) {
                  final selected = i == currentIndex;
                  return GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(
                      width: 72,
                      height: 56,
                      child: Icon(
                        selected ? _icons[i].$2 : _icons[i].$1,
                        color: selected ? AppColors.brand : inactiveColor,
                        size: 30,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// Placeholder for unimplemented screens
// ============================================================

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.construction,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'Screen not yet implemented',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Error screen
// ============================================================

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({this.error});

  final Exception? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Error')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Page not found', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            if (error != null)
              Text(
                error.toString(),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go(RoutePaths.home),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    );
  }
}
