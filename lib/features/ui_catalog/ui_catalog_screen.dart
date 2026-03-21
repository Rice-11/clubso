/// UI Preview Catalog — debug-only index of all mobile screens.
///
/// Access from the login screen's debug icon. Each entry opens a
/// static replica of the screen with hardcoded mock data.
///
/// Design: Vercel Geist-inspired — minimal, monochrome, typographic.
library;

import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';

// Previews — Auth
import 'previews/auth/preview_login.dart';
import 'previews/auth/preview_forgot_password.dart';
import 'previews/auth/preview_two_factor.dart';
import 'previews/auth/preview_registration.dart';
import 'previews/auth/preview_reset_password.dart';
import 'previews/auth/preview_maintenance.dart';
import 'previews/auth/preview_student_login.dart';

// Previews — Feed / Social
import 'previews/feed/preview_feed.dart';
import 'previews/feed/preview_create_post.dart';
import 'previews/feed/preview_poll_post.dart';

// Previews — Club
import 'previews/club/preview_discover.dart';
import 'previews/club/preview_discover_search.dart';
import 'previews/club/preview_club_detail.dart';
import 'previews/club/preview_club_apply.dart';
import 'previews/club/preview_club_members.dart';
import 'previews/club/preview_club_dashboard.dart';
import 'previews/club/preview_club_documents.dart';
import 'previews/club/preview_leader_applications.dart';
import 'previews/club/preview_leadership_transfer.dart';
import 'previews/club/preview_my_clubs.dart';
import 'previews/club/preview_my_applications.dart';
import 'previews/club/preview_club_events.dart';
import 'previews/club/preview_comment_moderation.dart';
import 'previews/club/preview_club_directory.dart';
import 'previews/club/preview_club_profile.dart';

// Previews — Event
import 'previews/event/preview_event_detail.dart';
import 'previews/event/preview_create_event.dart';
import 'previews/event/preview_check_in_scanner.dart';
import 'previews/event/preview_event_registrations.dart';
import 'previews/event/preview_event_delay.dart';
import 'previews/event/preview_presence_marking.dart';
import 'previews/event/preview_my_events.dart';
import 'previews/event/preview_moment_bucket.dart';
import 'previews/event/preview_event_cancel.dart';

// Previews — Profile
import 'previews/profile/preview_profile.dart';
import 'previews/profile/preview_edit_profile.dart';
import 'previews/profile/preview_digital_id.dart';
import 'previews/profile/preview_settings.dart';
import 'previews/profile/preview_change_password.dart';
import 'previews/profile/preview_notification_prefs.dart';
import 'previews/profile/preview_participation_summary.dart';
import 'previews/profile/preview_public_profile.dart';

// Previews — Badges, Notifications, AI
import 'previews/badges/preview_my_badges.dart';
import 'previews/notifications/preview_notification_center.dart';
import 'previews/ai_assistant/preview_ai_assistant.dart';

// Previews — Home
import 'previews/home/preview_leader_quick_actions.dart';

// Previews — Timetable
import 'previews/timetable/preview_timetable.dart';
import 'previews/timetable/preview_timetable_sync.dart';

// Previews — Experiments (design tuning)
import 'previews/experiments/preview_design_components.dart';
import 'previews/experiments/preview_gradient_backgrounds.dart';
import 'previews/experiments/preview_pulse_loading_button.dart';

// Previews — Overlays & Sheets
import 'previews/overlays/preview_app_toast.dart';
import 'previews/overlays/preview_application_detail_sheet.dart';
import 'previews/overlays/preview_manage_member_sheet.dart';
import 'previews/overlays/preview_comment_sheet.dart';
import 'previews/overlays/preview_report_sheet.dart';
import 'previews/overlays/preview_suspension_appeal_sheet.dart';
import 'previews/overlays/preview_checkin_overlay.dart';

// Previews — Timetable (new)
import 'previews/timetable/preview_timetable_webview.dart';

class UiCatalogScreen extends StatelessWidget {
  const UiCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: Text(
          'UI Catalog',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.grey),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // ── Header ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CLUBSO',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.black,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Design system components and screen previews',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.grey),

          // ── Experiments ─────────────────────────────────────
          _CatalogSection(
            title: 'Experiments',
            count: 3,
            items: [
              _CatalogItem(
                title: 'Design Components',
                route: 'UI design rulebook',
                builder: () => const PreviewDesignComponents(),
              ),
              _CatalogItem(
                title: 'Gradient Backgrounds',
                route: 'animated mesh / blob / aurora options',
                builder: () => const PreviewGradientBackgrounds(),
              ),
              _CatalogItem(
                title: 'Pulse Loading Button',
                route: 'interactive loading button widget',
                builder: () => const PreviewPulseLoadingButton(),
              ),
            ],
          ),

          // ── Auth ────────────────────────────────────────────
          _CatalogSection(
            title: 'Authentication',
            count: 7,
            items: [
              _CatalogItem(
                title: 'Student Login',
                route: '/login (current)',
                builder: () => const PreviewStudentLogin(),
              ),
              _CatalogItem(
                title: 'Login (Legacy)',
                route: '/login (old)',
                builder: () => const PreviewLogin(),
              ),
              _CatalogItem(
                title: 'Registration',
                route: '/register',
                builder: () => const PreviewRegistration(),
              ),
              _CatalogItem(
                title: 'Forgot Password',
                route: '/forgot-password',
                builder: () => const PreviewForgotPassword(),
              ),
              _CatalogItem(
                title: 'Reset Password',
                route: '/reset-password',
                builder: () => const PreviewResetPassword(),
              ),
              _CatalogItem(
                title: '2FA Verification',
                route: '/verify-otp',
                builder: () => const PreviewTwoFactor(),
              ),
              _CatalogItem(
                title: 'Maintenance Lockout',
                route: '/maintenance',
                builder: () => const PreviewMaintenance(),
              ),
            ],
          ),

          // ── Feed / Social ───────────────────────────────────
          _CatalogSection(
            title: 'Feed & Social',
            count: 3,
            items: [
              _CatalogItem(
                title: 'Feed (Home Tab)',
                route: '/ — main tab',
                builder: () => const PreviewFeed(),
              ),
              _CatalogItem(
                title: 'Create Post',
                route: '/post/create',
                builder: () => const PreviewCreatePost(),
              ),
              _CatalogItem(
                title: 'Poll Post',
                route: 'interactive mock',
                builder: () => const PreviewPollPost(),
              ),
            ],
          ),

          // ── Club ────────────────────────────────────────────
          _CatalogSection(
            title: 'Club',
            count: 15,
            items: [
              _CatalogItem(
                title: 'Club Directory',
                route: '/clubs',
                builder: () => const PreviewClubDirectory(),
              ),
              _CatalogItem(
                title: 'Club Profile',
                route: '/club/:id/profile',
                builder: () => const PreviewClubProfile(),
              ),
              _CatalogItem(
                title: 'Discover (Tab)',
                route: '/discover',
                builder: () => const PreviewDiscover(),
              ),
              _CatalogItem(
                title: 'Discover Search',
                route: '/discover/search',
                builder: () => const PreviewDiscoverSearch(),
              ),
              _CatalogItem(
                title: 'Club Detail',
                route: '/club/:id',
                builder: () => const PreviewClubDetail(),
              ),
              _CatalogItem(
                title: 'Club Apply',
                route: '/club/:id/apply',
                builder: () => const PreviewClubApply(),
              ),
              _CatalogItem(
                title: 'Club Members',
                route: '/club/:id/members',
                builder: () => const PreviewClubMembers(),
              ),
              _CatalogItem(
                title: 'Club Dashboard',
                route: '/club/:id/dashboard',
                builder: () => const PreviewClubDashboard(),
              ),
              _CatalogItem(
                title: 'Club Documents',
                route: '/club/:id/documents',
                builder: () => const PreviewClubDocuments(),
              ),
              _CatalogItem(
                title: 'Leader Applications',
                route: '/club/:id/applications',
                builder: () => const PreviewLeaderApplications(),
              ),
              _CatalogItem(
                title: 'Leadership Transfer',
                route: '/club/:id/transfer',
                builder: () => const PreviewLeadershipTransfer(),
              ),
              _CatalogItem(
                title: 'My Clubs',
                route: '/my-clubs',
                builder: () => const PreviewMyClubs(),
              ),
              _CatalogItem(
                title: 'My Applications',
                route: '/my-applications',
                builder: () => const PreviewMyApplications(),
              ),
              _CatalogItem(
                title: 'Club Events',
                route: '/club/:id/events',
                builder: () => const PreviewClubEvents(),
              ),
              _CatalogItem(
                title: 'Comment Moderation',
                route: '/club/:id/moderation',
                builder: () => const PreviewCommentModeration(),
              ),
            ],
          ),

          // ── Event ───────────────────────────────────────────
          _CatalogSection(
            title: 'Event',
            count: 9,
            items: [
              _CatalogItem(
                title: 'Event Detail',
                route: '/event/:id',
                builder: () => const PreviewEventDetail(),
              ),
              _CatalogItem(
                title: 'Create Event',
                route: '/event/create',
                builder: () => const PreviewCreateEvent(),
              ),
              _CatalogItem(
                title: 'QR Check-In Scanner',
                route: '/event/:id/check-in',
                builder: () => const PreviewCheckInScanner(),
              ),
              _CatalogItem(
                title: 'Event Registrations',
                route: '/event/:id/registrations',
                builder: () => const PreviewEventRegistrations(),
              ),
              _CatalogItem(
                title: 'Event Delay',
                route: '/event/:id/delay',
                builder: () => const PreviewEventDelay(),
              ),
              _CatalogItem(
                title: 'Presence Marking',
                route: '/event/:id/presence',
                builder: () => const PreviewPresenceMarking(),
              ),
              _CatalogItem(
                title: 'My Events',
                route: '/my-events',
                builder: () => const PreviewMyEvents(),
              ),
              _CatalogItem(
                title: 'Moment Bucket',
                route: '/event/:id/moments',
                builder: () => const PreviewMomentBucket(),
              ),
              _CatalogItem(
                title: 'Event Cancel',
                route: '/event/:id/cancel',
                builder: () => const PreviewEventCancel(),
              ),
            ],
          ),

          // ── Profile ─────────────────────────────────────────
          _CatalogSection(
            title: 'Profile',
            count: 8,
            items: [
              _CatalogItem(
                title: 'Profile (Tab)',
                route: '/profile',
                builder: () => const PreviewProfile(),
              ),
              _CatalogItem(
                title: 'Edit Profile',
                route: '/profile/edit',
                builder: () => const PreviewEditProfile(),
              ),
              _CatalogItem(
                title: 'Digital ID',
                route: '/profile/digital-id',
                builder: () => const PreviewDigitalId(),
              ),
              _CatalogItem(
                title: 'Settings',
                route: '/profile/settings',
                builder: () => const PreviewSettings(),
              ),
              _CatalogItem(
                title: 'Change Password',
                route: '/profile/change-password',
                builder: () => const PreviewChangePassword(),
              ),
              _CatalogItem(
                title: 'Notification Preferences',
                route: '/profile/notification-prefs',
                builder: () => const PreviewNotificationPrefs(),
              ),
              _CatalogItem(
                title: 'Participation Summary',
                route: '/profile/participation',
                builder: () => const PreviewParticipationSummary(),
              ),
              _CatalogItem(
                title: 'Public Profile',
                route: '/profile/:id/view',
                builder: () => const PreviewPublicProfile(),
              ),
            ],
          ),

          // ── Badges ──────────────────────────────────────────
          _CatalogSection(
            title: 'Badges',
            count: 1,
            items: [
              _CatalogItem(
                title: 'My Badges',
                route: '/profile/badges',
                builder: () => const PreviewMyBadges(),
              ),
            ],
          ),

          // ── Notifications ───────────────────────────────────
          _CatalogSection(
            title: 'Notifications',
            count: 1,
            items: [
              _CatalogItem(
                title: 'Notification Center',
                route: '/notifications',
                builder: () => const PreviewNotificationCenter(),
              ),
            ],
          ),

          // ── Overlays & Sheets ────────────────────────────────
          _CatalogSection(
            title: 'Overlays & Sheets',
            count: 7,
            items: [
              _CatalogItem(
                title: 'App Toast System',
                route: 'error · success · info pills',
                builder: () => const PreviewAppToast(),
              ),
              _CatalogItem(
                title: 'Application Detail Sheet',
                route: 'leader reviews application',
                builder: () => const PreviewApplicationDetailSheet(),
              ),
              _CatalogItem(
                title: 'Manage Member Sheet',
                route: 'role change · kick · suspend · ban',
                builder: () => const PreviewManageMemberSheet(),
              ),
              _CatalogItem(
                title: 'Comment Sheet',
                route: 'post comments bottom sheet',
                builder: () => const PreviewCommentSheet(),
              ),
              _CatalogItem(
                title: 'Report Sheet',
                route: 'report post or comment',
                builder: () => const PreviewReportSheet(),
              ),
              _CatalogItem(
                title: 'Suspension Appeal Sheet',
                route: 'appeal club suspension',
                builder: () => const PreviewSuspensionAppealSheet(),
              ),
              _CatalogItem(
                title: 'Check-In Overlay',
                route: 'digital ID scan success',
                builder: () => const PreviewCheckinOverlay(),
              ),
            ],
          ),

          // ── AI Assistant ────────────────────────────────────
          _CatalogSection(
            title: 'AI Assistant',
            count: 1,
            items: [
              _CatalogItem(
                title: 'CLUBSO Assistant',
                route: '/ai-assistant',
                builder: () => const PreviewAiAssistant(),
              ),
            ],
          ),

          // ── Home ─────────────────────────────────────────────
          _CatalogSection(
            title: 'Home',
            count: 1,
            items: [
              _CatalogItem(
                title: 'Leader Quick Actions',
                route: '/home/quick-actions',
                builder: () => const PreviewLeaderQuickActions(),
              ),
            ],
          ),

          // ── Timetable ────────────────────────────────────────
          _CatalogSection(
            title: 'Timetable',
            count: 3,
            items: [
              _CatalogItem(
                title: 'My Timetable',
                route: '/timetable',
                builder: () => const PreviewTimetable(),
              ),
              _CatalogItem(
                title: 'Timetable Sync',
                route: '/timetable/sync',
                builder: () => const PreviewTimetableSync(),
              ),
              _CatalogItem(
                title: 'Timetable Import (WebView)',
                route: '/timetable/import',
                builder: () => const PreviewTimetableWebView(),
              ),
            ],
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// Catalog section — groups items under a label
// ═════════════════════════════════════════════════════════════════════════

class _CatalogSection extends StatelessWidget {
  const _CatalogSection({
    required this.title,
    required this.count,
    required this.items,
  });

  final String title;
  final int count;
  final List<_CatalogItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            children: [
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.greyDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Items
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                items[i],
                if (i < items.length - 1)
                  Divider(height: 1, thickness: 1, color: AppColors.grey),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// Catalog item — taps to push the preview
// ═════════════════════════════════════════════════════════════════════════

class _CatalogItem extends StatelessWidget {
  const _CatalogItem({
    required this.title,
    required this.route,
    required this.builder,
  });

  final String title;
  final String route;
  final Widget Function() builder;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => builder())),
      borderRadius: BorderRadius.circular(7),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    route,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.greyDark.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }
}
