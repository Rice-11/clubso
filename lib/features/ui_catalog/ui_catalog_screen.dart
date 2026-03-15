/// UI Preview Catalog — debug-only index of all mobile screens.
///
/// Access from the login screen's debug icon. Each entry opens a
/// static replica of the screen with hardcoded mock data.
library;

import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';

// Previews — Auth
import 'previews/auth/preview_login.dart';
import 'previews/auth/preview_forgot_password.dart';
import 'previews/auth/preview_two_factor.dart';

// Previews — Feed / Social
import 'previews/feed/preview_feed.dart';
import 'previews/feed/preview_post_detail.dart';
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

// Previews — Event
import 'previews/event/preview_event_detail.dart';
import 'previews/event/preview_create_event.dart';
import 'previews/event/preview_check_in_scanner.dart';
import 'previews/event/preview_event_registrations.dart';
import 'previews/event/preview_event_delay.dart';
import 'previews/event/preview_presence_marking.dart';
import 'previews/event/preview_my_events.dart';
import 'previews/event/preview_moment_bucket.dart';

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

// Previews — Experiments (design tuning)
import 'previews/experiments/preview_gradient_backgrounds.dart';
import 'previews/experiments/preview_design_components.dart';

class UiCatalogScreen extends StatelessWidget {
  const UiCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('UI Preview Catalog'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          // Banner
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.deepPurple.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.palette_outlined,
                  color: Colors.deepPurple,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Design Preview Mode',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.deepPurple,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Static replicas with mock data — no backend calls',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Experiments (design tuning) ─────────────────────
          _SectionHeader(title: 'Experiments', icon: Icons.science_outlined),
          _ScreenTile(
            title: 'Design Components',
            subtitle: 'Live preview of the CLUBSO UI design rulebook',
            icon: Icons.design_services_outlined,
            builder: () => const PreviewDesignComponents(),
          ),
          _ScreenTile(
            title: 'Gradient Backgrounds',
            subtitle: 'Compare animated gradient options for login',
            icon: Icons.gradient,
            builder: () => const PreviewGradientBackgrounds(),
          ),

          // ── Auth ──────────────────────────────────────────────
          _SectionHeader(title: 'Authentication', icon: Icons.lock_outlined),
          _ScreenTile(
            title: 'Login',
            subtitle: '/login',
            icon: Icons.login,
            builder: () => const PreviewLogin(),
          ),
          _ScreenTile(
            title: 'Forgot Password',
            subtitle: '/forgot-password',
            icon: Icons.lock_reset,
            builder: () => const PreviewForgotPassword(),
          ),
          _ScreenTile(
            title: '2FA Verification',
            subtitle: '/verify-otp',
            icon: Icons.security,
            builder: () => const PreviewTwoFactor(),
          ),

          // ── Feed / Social ─────────────────────────────────────
          _SectionHeader(title: 'Feed & Social', icon: Icons.dynamic_feed),
          _ScreenTile(
            title: 'Feed (Home Tab)',
            subtitle: '/ — main tab',
            icon: Icons.home,
            builder: () => const PreviewFeed(),
          ),
          _ScreenTile(
            title: 'Post Detail',
            subtitle: '/post/:id',
            icon: Icons.article,
            builder: () => const PreviewPostDetail(),
          ),
          _ScreenTile(
            title: 'Create Post',
            subtitle: '/post/create',
            icon: Icons.edit_note,
            builder: () => const PreviewCreatePost(),
          ),
          _ScreenTile(
            title: 'Poll Post',
            subtitle: 'interactive mock — vote, see results, reset',
            icon: Icons.poll_outlined,
            builder: () => const PreviewPollPost(),
          ),

          // ── Club ──────────────────────────────────────────────
          _SectionHeader(title: 'Club', icon: Icons.groups),
          _ScreenTile(
            title: 'Discover (Tab)',
            subtitle: '/discover — main tab',
            icon: Icons.explore,
            builder: () => const PreviewDiscover(),
          ),
          _ScreenTile(
            title: 'Discover Search',
            subtitle: '/discover/search',
            icon: Icons.search,
            builder: () => const PreviewDiscoverSearch(),
          ),
          _ScreenTile(
            title: 'Club Detail',
            subtitle: '/club/:id',
            icon: Icons.info_outline,
            builder: () => const PreviewClubDetail(),
          ),
          _ScreenTile(
            title: 'Club Apply',
            subtitle: '/club/:id/apply',
            icon: Icons.person_add,
            builder: () => const PreviewClubApply(),
          ),
          _ScreenTile(
            title: 'Club Members',
            subtitle: '/club/:id/members',
            icon: Icons.people,
            builder: () => const PreviewClubMembers(),
          ),
          _ScreenTile(
            title: 'Club Dashboard (Leader)',
            subtitle: '/club/:id/dashboard',
            icon: Icons.dashboard,
            builder: () => const PreviewClubDashboard(),
          ),
          _ScreenTile(
            title: 'Club Documents',
            subtitle: '/club/:id/documents',
            icon: Icons.folder,
            builder: () => const PreviewClubDocuments(),
          ),
          _ScreenTile(
            title: 'Leader Applications',
            subtitle: '/club/:id/applications',
            icon: Icons.assignment,
            builder: () => const PreviewLeaderApplications(),
          ),
          _ScreenTile(
            title: 'Leadership Transfer',
            subtitle: '/club/:id/transfer',
            icon: Icons.swap_horiz,
            builder: () => const PreviewLeadershipTransfer(),
          ),
          _ScreenTile(
            title: 'My Clubs',
            subtitle: '/my-clubs',
            icon: Icons.group_work,
            builder: () => const PreviewMyClubs(),
          ),
          _ScreenTile(
            title: 'My Applications',
            subtitle: '/my-applications',
            icon: Icons.pending_actions,
            builder: () => const PreviewMyApplications(),
          ),
          _ScreenTile(
            title: 'Club Events',
            subtitle: '/club/:id/events',
            icon: Icons.event_available,
            builder: () => const PreviewClubEvents(),
          ),
          _ScreenTile(
            title: 'Comment Moderation',
            subtitle: '/club/:id/moderation',
            icon: Icons.comment_bank,
            builder: () => const PreviewCommentModeration(),
          ),

          // ── Event ─────────────────────────────────────────────
          _SectionHeader(title: 'Event', icon: Icons.event),
          _ScreenTile(
            title: 'Event Detail',
            subtitle: '/event/:id',
            icon: Icons.event_note,
            builder: () => const PreviewEventDetail(),
          ),
          _ScreenTile(
            title: 'Create Event',
            subtitle: '/event/create',
            icon: Icons.add_circle,
            builder: () => const PreviewCreateEvent(),
          ),
          _ScreenTile(
            title: 'QR Check-In Scanner',
            subtitle: '/event/:id/check-in',
            icon: Icons.qr_code_scanner,
            builder: () => const PreviewCheckInScanner(),
          ),
          _ScreenTile(
            title: 'Event Registrations',
            subtitle: '/event/:id/registrations',
            icon: Icons.how_to_reg,
            builder: () => const PreviewEventRegistrations(),
          ),
          _ScreenTile(
            title: 'Event Delay',
            subtitle: '/event/:id/delay',
            icon: Icons.schedule,
            builder: () => const PreviewEventDelay(),
          ),
          _ScreenTile(
            title: 'Presence Marking',
            subtitle: '/event/:id/presence',
            icon: Icons.checklist,
            builder: () => const PreviewPresenceMarking(),
          ),
          _ScreenTile(
            title: 'My Events',
            subtitle: '/my-events',
            icon: Icons.calendar_today,
            builder: () => const PreviewMyEvents(),
          ),
          _ScreenTile(
            title: 'Moment Bucket',
            subtitle: '/event/:id/moments',
            icon: Icons.photo_library,
            builder: () => const PreviewMomentBucket(),
          ),

          // ── Profile ───────────────────────────────────────────
          _SectionHeader(title: 'Profile', icon: Icons.person),
          _ScreenTile(
            title: 'Profile (Tab)',
            subtitle: '/profile — main tab',
            icon: Icons.person,
            builder: () => const PreviewProfile(),
          ),
          _ScreenTile(
            title: 'Edit Profile',
            subtitle: '/profile/edit',
            icon: Icons.edit,
            builder: () => const PreviewEditProfile(),
          ),
          _ScreenTile(
            title: 'Digital ID',
            subtitle: '/profile/digital-id',
            icon: Icons.qr_code,
            builder: () => const PreviewDigitalId(),
          ),
          _ScreenTile(
            title: 'Settings',
            subtitle: '/profile/settings',
            icon: Icons.settings,
            builder: () => const PreviewSettings(),
          ),
          _ScreenTile(
            title: 'Change Password',
            subtitle: '/profile/change-password',
            icon: Icons.lock_outline,
            builder: () => const PreviewChangePassword(),
          ),
          _ScreenTile(
            title: 'Notification Preferences',
            subtitle: '/profile/notification-prefs',
            icon: Icons.tune,
            builder: () => const PreviewNotificationPrefs(),
          ),
          _ScreenTile(
            title: 'Participation Summary',
            subtitle: '/profile/participation',
            icon: Icons.bar_chart,
            builder: () => const PreviewParticipationSummary(),
          ),
          _ScreenTile(
            title: 'Public Profile',
            subtitle: '/profile/:id/view',
            icon: Icons.person_search,
            builder: () => const PreviewPublicProfile(),
          ),

          // ── Badges ────────────────────────────────────────────
          _SectionHeader(title: 'Badges', icon: Icons.emoji_events),
          _ScreenTile(
            title: 'My Badges',
            subtitle: '/profile/badges',
            icon: Icons.military_tech,
            builder: () => const PreviewMyBadges(),
          ),

          // ── Notifications ─────────────────────────────────────
          _SectionHeader(title: 'Notifications', icon: Icons.notifications),
          _ScreenTile(
            title: 'Notification Center',
            subtitle: '/notifications',
            icon: Icons.notifications_active,
            builder: () => const PreviewNotificationCenter(),
          ),

          // ── AI Assistant ──────────────────────────────────────
          _SectionHeader(title: 'AI Assistant', icon: Icons.smart_toy),
          _ScreenTile(
            title: 'CLUBSO Assistant',
            subtitle: '/ai-assistant',
            icon: Icons.chat,
            builder: () => const PreviewAiAssistant(),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// Section header
// ═════════════════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.deepPurple),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: Colors.deepPurple,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// Screen tile — taps to push the preview
// ═════════════════════════════════════════════════════════════════════════

class _ScreenTile extends StatelessWidget {
  const _ScreenTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget Function() builder;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.brandLight,
        child: Icon(icon, size: 18, color: AppColors.brandDark),
      ),
      title: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.greyDark),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => builder())),
    );
  }
}
