/// Navigation routes and redirects for both mobile and admin web.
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
// Load the admin pages only after someone visits /admin so mobile users do not download them.
import 'package:clubso/features/admin/dashboard/screens/dashboard_shell.dart'
    deferred as admin_shell;
import 'package:clubso/features/shared/auth/screens/maintenance_screen.dart';
import 'package:clubso/features/shared/auth/screens/student_login_screen.dart';
import 'package:clubso/features/shared/auth/screens/registration_screen.dart';
import 'package:clubso/features/shared/auth/screens/forgot_password_screen.dart';
import 'package:clubso/features/shared/auth/providers/auth_providers.dart';
import 'package:clubso/features/shared/auth/screens/two_factor_screen.dart';
import 'package:clubso/features/mobile/profile/providers/profile_provider.dart';

import 'package:clubso/features/mobile/social/screens/feed_screen.dart';
import 'package:clubso/features/mobile/social/screens/create_post_screen.dart';
import 'package:clubso/features/mobile/social/screens/moment_bucket_screen.dart';
import 'package:clubso/features/mobile/social/screens/comment_moderation_screen.dart';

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

import 'package:clubso/features/mobile/event/models/event_model.dart';
import 'package:clubso/features/mobile/event/screens/event_detail_screen.dart';
import 'package:clubso/features/mobile/event/screens/create_event_screen.dart';
import 'package:clubso/features/mobile/event/screens/check_in_scanner_screen.dart';
import 'package:clubso/features/mobile/event/screens/event_registrations_screen.dart';
import 'package:clubso/features/mobile/event/screens/presence_marking_screen.dart';
import 'package:clubso/features/mobile/event/screens/my_events_screen.dart';
import 'package:clubso/features/mobile/event/screens/club_events_screen.dart';
import 'package:clubso/features/mobile/event/screens/venue_timetable_screen.dart';

import 'package:clubso/features/mobile/profile/screens/profile_screen.dart';
import 'package:clubso/features/mobile/profile/screens/edit_profile_screen.dart';
import 'package:clubso/features/mobile/profile/screens/settings_screen.dart';
import 'package:clubso/features/mobile/profile/screens/digital_id_screen.dart';
import 'package:clubso/features/mobile/profile/screens/change_password_screen.dart';
import 'package:clubso/features/mobile/profile/screens/notification_preferences_screen.dart';
import 'package:clubso/features/mobile/profile/screens/participation_summary_screen.dart';
import 'package:clubso/features/mobile/profile/screens/public_profile_screen.dart';

import 'package:clubso/features/mobile/badges/screens/my_badges_screen.dart';

import 'package:clubso/features/mobile/notification/screens/notification_center_screen.dart';
import 'package:clubso/features/mobile/notification/providers/notification_providers.dart';
import 'package:clubso/features/mobile/notification/repositories/notification_repository.dart';
import 'package:clubso/features/mobile/notification/models/notification_model.dart'
    as mobile_notification;
import 'package:clubso/core/widgets/app_toast.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:clubso/features/mobile/ai_assistant/screens/role_aware_ai_screen.dart';

import 'package:clubso/features/mobile/timetable/screens/screens.dart';

import 'package:clubso/features/ui_catalog/ui_catalog_screen.dart';

import 'package:clubso/features/admin/analytics/screens/club_health_screen.dart';
import 'package:clubso/features/admin/analytics/screens/admin_club_action_screen.dart';
import 'package:clubso/features/shared/auth/screens/login_screen.dart';
import 'package:clubso/features/shared/auth/screens/admin_otp_screen.dart';
import 'package:clubso/features/shared/splash/app_splash_screen.dart';

// Tells the router to re-check redirects when login state changes.
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  void notify() => notifyListeners();

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// True if a logged-out mobile user is allowed to stay on [path].
bool canStayLoggedOutOnMobilePath({
  required String path,
  required bool isMaintenancePath,
}) {
  return path == RoutePaths.login ||
      path == RoutePaths.forgotPassword ||
      path == RoutePaths.uiCatalog ||
      isMaintenancePath;
}

final routerProvider = Provider<GoRouter>((ref) {
  // Buffer auth updates until Supabase finishes starting up on cold launch.
  final authProxy = StreamController<dynamic>.broadcast();
  StreamSubscription<dynamic>? authSub;

  void connectAuthStream() {
    authSub?.cancel();
    final authRepo = ref.read(authRepositoryProvider);
    authSub = authRepo.authStateChanges.listen(authProxy.add);
  }

  if (SupabaseService.isInitialized) {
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

  // Re-check redirects after login checks or 2FA state changes.
  ref.listen(navBlockedProvider, (_, _) => notifier.notify());
  ref.listen(pendingTwoFactorEmailProvider, (_, _) => notifier.notify());

  // Wait for the profile to load or clear before deciding where to send the user,
  // so existing users are not wrongly sent to /register on startup.
  ref.listen<ProfileState>(profileProvider, (prev, next) {
    // Only refresh when signing in or out, not on profile edits (which would re-push the page).
    final wasLoaded = prev?.profile != null;
    final isLoaded = next.profile != null;
    if (wasLoaded != isLoaded) notifier.notify();
  });

  // Keep listening for emergency lockdown so redirects happen right away.
  ref.watch(governanceServiceProvider);
  ref.listen(systemStatusProvider, (previous, next) => notifier.notify());

  return GoRouter(
    initialLocation: RoutePaths.splash,
    // Off so routing does not flood the console with logs.
    debugLogDiagnostics: false,
    refreshListenable: notifier,
    redirect: (context, state) {
      final path = state.matchedLocation;

      // Always let the splash screen run first to start up services.
      if (path == RoutePaths.splash) return null;

      final isAdminRoute = path.startsWith('/admin');
      final isMaintenancePath = path == RoutePaths.maintenance;
      final isAuthPath =
          path == RoutePaths.login ||
          path == RoutePaths.register ||
          path == RoutePaths.verifyOtp ||
          path == RoutePaths.forgotPassword ||
          path == RoutePaths.uiCatalog;

      // Emergency lockdown applies to students only, not admins.
      final systemStatus = ref.read(governanceServiceProvider).currentStatus;
      if (systemStatus.isEmergency && !isAdminRoute && !isMaintenancePath) {
        return RoutePaths.maintenance;
      }
      if (!systemStatus.isEmergency && isMaintenancePath) {
        return RoutePaths.home;
      }

      if (kIsWeb) {
        // Pause automatic page redirects until we check if this user is an admin, so non-admins do not briefly land on the admin page.
        if (ref.read(navBlockedProvider)) return null;

        // Send admins who passed password check to the 2FA screen before letting them in.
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

        if (!isLoggedIn &&
            !isLoginPath &&
            !isAdminOtpPath &&
            !isMaintenancePath) {
          return RoutePaths.adminLogin;
        }
        if (isLoggedIn && !isAdminRoute && !isMaintenancePath) {
          return RoutePaths.adminDashboard;
        }
        if (isLoggedIn && isLoginPath) {
          return RoutePaths.adminDashboard;
        }
        return null;
      }

      if (isAdminRoute) {
        return RoutePaths.home;
      }

      if (!kIsWeb) {
        // Wait until post-login checks finish before redirecting.
        if (ref.read(navBlockedProvider)) return null;

        final pendingEmail = ref.read(pendingTwoFactorEmailProvider);
        final isVerifyOtpPath = path == RoutePaths.verifyOtp;

        if (pendingEmail != null) {
          return isVerifyOtpPath ? null : RoutePaths.verifyOtp;
        }

        // Check Supabase directly instead of a cached provider so sign-out takes effect right away.
        final isLoggedIn = SupabaseService.isAuthenticated;
        if (!isLoggedIn) {
          final canStayLoggedOut = canStayLoggedOutOnMobilePath(
            path: path,
            isMaintenancePath: isMaintenancePath,
          );
          if (!canStayLoggedOut) return RoutePaths.login;
        }

        if (isLoggedIn) {
          // Wait until the profile finishes loading so existing users without the new metadata flag are not briefly sent to /register.
          final profileState = ref.read(profileProvider);
          if (profileState.isLoading && profileState.profile == null) {
            return null;
          }

          // Accept either the new metadata flag or an existing university ID for older accounts.
          final meta = SupabaseService.currentUser?.userMetadata;
          final metaComplete = meta?['registration_complete'] == true;
          final profileComplete =
              ref.read(profileProvider).profile?.universityId.isNotEmpty ==
              true;
          final isRegistered = metaComplete || profileComplete;

          if (!isRegistered &&
              path != RoutePaths.register &&
              !isMaintenancePath) {
            return RoutePaths.register;
          }

          if (isRegistered && (isAuthPath || isVerifyOtpPath)) {
            return RoutePaths.home;
          }
        }
      }

      return null;
    },

    errorBuilder: (context, state) => _ErrorScreen(error: state.error),

    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const AppSplashScreen(),
      ),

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

      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const StudentLoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        name: RouteNames.register,
        // Slide in from the right to match the swipe gesture on the login screen.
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.feed,
                builder: (context, state) => const FeedScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.discover,
                name: RouteNames.discover,
                builder: (context, state) => const DiscoverScreen(),
              ),
            ],
          ),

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

      GoRoute(
        path: RoutePaths.discoverSearch,
        name: RouteNames.discoverSearch,
        builder: (context, state) => const DiscoverSearchScreen(),
      ),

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

      GoRoute(
        path: RoutePaths.publicProfile,
        name: RouteNames.publicProfile,
        builder: (context, state) {
          final profileId = state.pathParameters['id']!;
          return PublicProfileScreen(profileId: profileId);
        },
      ),

      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (context, state) {
          final profileId = ref.read(profileProvider).profile?.profileId ?? '';
          return NotificationCenterScreen(profileId: profileId);
        },
      ),

      GoRoute(
        path: RoutePaths.aiAssistant,
        name: RouteNames.aiAssistant,
        builder: (context, state) => const RoleAwareAiScreen(),
      ),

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

      // Keep /event/create above /event/:id so "create" is not matched as an event ID.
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

      // Keep /post/create above /post/:id so "create" is not matched as a post ID.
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
      // Top-level so the admin sidebar does not wrap the login screen.
      GoRoute(
        path: RoutePaths.adminLogin,
        name: RouteNames.adminLogin,
        builder: (context, state) => const LoginScreen(),
      ),

      // Top-level so it stays reachable while signed out during 2FA.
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

/// Shown briefly while the admin pages download after login.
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

/// Slides in from the left when opened by swiping right on Leader Quick Actions.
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
      final profile = ref.read(profileProvider).profile;
      if (profile != null) {
        ref.read(notificationsProvider.notifier).load(profile.profileId);
        NotificationRepository.instance.checkAndSendEventReminders(
          profile.profileId,
        );
        _startNotificationRealtime(profile.profileId);
      }
      // Check screen brightness once the first frame finishes drawing.
      _sampleBrightness();
    });
  }

  @override
  void didUpdateWidget(_MobileShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIndex = widget.navigationShell.currentIndex;
    if (newIndex != _lastIndex) {
      _lastIndex = newIndex;
      // Wait briefly for the new tab to draw before checking its brightness.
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
    await ref.read(notificationsProvider.notifier).load(profileId);

    // Skip showing too many popups if several notifications arrive at once.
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
      // Capture a tiny low-res snapshot to check background brightness fast.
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

      // Only check the bottom 25% of the screen behind the floating nav bar.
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
    // Blend from bright-background colors (0) to dark-background colors (1).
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
