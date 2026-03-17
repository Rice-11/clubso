/// GoRouter configuration for CLUBSO.
///
/// Defines the app's navigation structure for both mobile and admin.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'route_names.dart';
import 'package:clubso/core/services/governance_service.dart';
import 'package:clubso/core/services/supabase_service.dart';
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
import 'package:clubso/features/mobile/social/screens/post_detail_screen.dart';
import 'package:clubso/features/mobile/social/screens/create_post_screen.dart';
import 'package:clubso/features/mobile/social/screens/moment_bucket_screen.dart';
import 'package:clubso/features/mobile/social/screens/comment_moderation_screen.dart';

// Mobile - Club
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
import 'package:clubso/features/mobile/club/screens/club_directory_screen.dart';
import 'package:clubso/features/mobile/club/screens/club_profile_screen.dart';

// Mobile - Event
import 'package:clubso/features/mobile/event/screens/event_detail_screen.dart';
import 'package:clubso/features/mobile/event/screens/create_event_screen.dart';
import 'package:clubso/features/mobile/event/screens/check_in_scanner_screen.dart';
import 'package:clubso/features/mobile/event/screens/event_registrations_screen.dart';
import 'package:clubso/features/mobile/event/screens/event_delay_screen.dart';
import 'package:clubso/features/mobile/event/screens/event_cancel_screen.dart';
import 'package:clubso/features/mobile/event/screens/presence_marking_screen.dart';
import 'package:clubso/features/mobile/event/screens/my_events_screen.dart';
import 'package:clubso/features/mobile/event/screens/club_events_screen.dart';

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

// Mobile - AI Assistant
import 'package:clubso/features/mobile/ai_assistant/screens/ai_assistant_screen.dart';

// UI Catalog (debug only)
import 'package:clubso/features/ui_catalog/ui_catalog_screen.dart';

// Admin
import 'package:clubso/features/shared/auth/screens/login_screen.dart';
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

// ============================================================
// Router provider
// ============================================================

/// The main router provider.
final routerProvider = Provider<GoRouter>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final notifier = _AuthRefreshNotifier(authRepo.authStateChanges);
  ref.onDispose(notifier.dispose);

  // Trigger GoRouter refresh when nav-gate providers change so the redirect
  // re-evaluates after the post-login async checks complete.
  ref.listen(navBlockedProvider, (_, _) => notifier.notify());
  ref.listen(pendingTwoFactorEmailProvider, (_, _) => notifier.notify());

  // Re-evaluate when the profile loads or clears. Without this, the router
  // evaluates on cold start / session restore BEFORE profileProvider has
  // finished its async load, which causes registered users to be redirected
  // to /register because profileComplete reads as false (profile still null).
  ref.listen<ProfileState>(profileProvider, (prev, next) {
    if (prev?.profile != next.profile) notifier.notify();
  });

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
      final systemStatus = GovernanceService.instance.currentStatus;
      if (systemStatus.isEmergency && !isAdminRoute && !isMaintenancePath) {
        return RoutePaths.maintenance;
      }
      if (!systemStatus.isEmergency && isMaintenancePath) {
        return RoutePaths.home;
      }

      // ── Web (Admin) Platform Routing ────────────────────────────────────
      if (kIsWeb) {
        final isLoggedIn = SupabaseService.isInitialized &&
            SupabaseService.currentUser != null;
        final isLoginPath =
            path == RoutePaths.login || path == RoutePaths.adminLogin;

        // Unauthenticated → admin login page
        if (!isLoggedIn && !isLoginPath && !isMaintenancePath) {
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
        if (!isLoggedIn && !isAuthPath && !isMaintenancePath) {
          return RoutePaths.login;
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
          final reason = GovernanceService.instance.currentStatus.reason;
          return MaintenanceScreen(reason: reason);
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
                  Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
                      .chain(CurveTween(curve: Curves.easeOutCubic)),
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
        builder: (context, state, navigationShell) {
          return _MobileShell(navigationShell: navigationShell);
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
                builder: (context, state) => const ClubDirectoryScreen(),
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
        builder: (context, state) => const AiAssistantScreen(),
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
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return ClubMembersScreen(clubId: clubId);
            },
          ),
          GoRoute(
            path: 'dashboard',
            name: RouteNames.clubDashboard,
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return ClubDashboardScreen(clubId: clubId);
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
            path: 'applications',
            name: RouteNames.leaderApplications,
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return LeaderApplicationsScreen(clubId: clubId);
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
            builder: (context, state) {
              final clubId = state.pathParameters['id']!;
              return ClubEventsScreen(clubId: clubId);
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
        builder: (context, state) {
          final clubId = state.uri.queryParameters['clubId'] ?? '';
          return CreateEventScreen(clubId: clubId);
        },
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
            path: 'delay',
            name: RouteNames.eventDelay,
            builder: (context, state) {
              final eventId = state.pathParameters['id']!;
              final clubId = state.extra as String? ?? '';
              return EventDelayScreen(eventId: eventId, clubId: clubId);
            },
          ),
          GoRoute(
            path: 'cancel',
            name: RouteNames.eventCancel,
            builder: (context, state) {
              final eventId = state.pathParameters['id']!;
              final clubId = state.extra as String? ?? '';
              return EventCancelScreen(eventId: eventId, clubId: clubId);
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
                isCheckedIn: extra?['isCheckedIn'] as bool? ?? false,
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
        builder: (context, state) {
          final params = state.uri.queryParameters;
          final clubId = params['clubId'] ?? '';
          final profile = ref.read(profileProvider).profile;
          final profileId = profile?.profileId ?? '';
          final universityId = profile?.universityId ?? '';
          return CreatePostScreen(
            clubId: clubId,
            profileId: profileId,
            universityId: universityId,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.postDetail,
        name: RouteNames.postDetail,
        builder: (context, state) {
          final postId = state.pathParameters['id']!;
          return PostDetailScreen(postId: postId);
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
// Mobile Shell with Bottom Navigation
// ============================================================

class _MobileShell extends ConsumerStatefulWidget {
  const _MobileShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<_MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends ConsumerState<_MobileShell> {
  @override
  void initState() {
    super.initState();
    // Load notifications and check event reminders on app start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profile = ref.read(profileProvider).profile;
      if (profile != null) {
        ref.read(notificationsProvider.notifier).load(profile.profileId);
        NotificationRepository.instance.checkAndSendEventReminders(
          profile.profileId,
        );
      }
    });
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
      }
    });

    final navBar = NavigationBar(
      selectedIndex: widget.navigationShell.currentIndex,
      onDestinationSelected: (index) {
        widget.navigationShell.goBranch(
          index,
          initialLocation: index == widget.navigationShell.currentIndex,
        );
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Feed',
        ),
        NavigationDestination(
          icon: Icon(Icons.explore_outlined),
          selectedIcon: Icon(Icons.explore),
          label: 'Discover',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );

    return Scaffold(body: widget.navigationShell, bottomNavigationBar: navBar);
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
