/// UI Catalog — debug-only component browser and screen previews.
///
/// Components tab — design system atoms grouped by tier:
///   Foundations · Elements · Patterns · Experiments
///
/// Screens tab — full-screen previews grouped by domain.
///
/// Design: Vercel Geist-inspired — minimal, monochrome, typographic.
library;

import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

// ── Design System — Foundations ───────────────────────────────────────────────
import 'previews/design_system/preview_colours.dart';
import 'previews/design_system/preview_typography.dart';
import 'previews/design_system/preview_spacing.dart';
import 'previews/design_system/preview_design_book.dart';

// ── Design System — Elements ──────────────────────────────────────────────────
import 'previews/design_system/preview_buttons.dart';
import 'previews/design_system/preview_text_fields.dart';
import 'previews/design_system/preview_chips.dart';
import 'previews/design_system/preview_avatars.dart';
import 'previews/design_system/preview_app_bar.dart';
import 'previews/design_system/preview_floating_app_bar.dart';
import 'previews/design_system/preview_states.dart';

// ── Design System — Patterns ──────────────────────────────────────────────────
import 'previews/design_system/preview_cards.dart';
import 'previews/design_system/preview_list_tiles.dart';
import 'previews/design_system/preview_bottom_cta.dart';
import 'previews/design_system/preview_overlays.dart';
import 'previews/design_system/preview_delivery_tracking_card.dart';

// ── Design System — Experiments ───────────────────────────────────────────────
import 'previews/experiments/preview_design_components.dart';
import 'previews/experiments/preview_gradient_backgrounds.dart';
import 'previews/design_system/preview_pulse_loading_button.dart' as ds;

// ── Screen Previews — Auth ────────────────────────────────────────────────────
import 'previews/auth/preview_student_login.dart';
import 'previews/auth/preview_login.dart';
import 'previews/auth/preview_registration.dart';
import 'previews/auth/preview_forgot_password.dart';
import 'previews/auth/preview_two_factor.dart';
import 'previews/auth/preview_maintenance.dart';

// ── Screen Previews — Feed ────────────────────────────────────────────────────
import 'previews/feed/preview_feed.dart';
import 'previews/feed/preview_create_post.dart';
import 'previews/feed/preview_poll_post.dart';

// ── Screen Previews — Club ────────────────────────────────────────────────────
import 'previews/club/preview_discover.dart';
import 'previews/club/preview_discover_search.dart';
import 'previews/club/preview_discover_ai_recommended.dart';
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

// ── Screen Previews — Event ───────────────────────────────────────────────────
import 'previews/event/preview_event_detail.dart';
import 'previews/event/preview_create_event.dart';
import 'previews/event/preview_check_in_scanner.dart';
import 'previews/event/preview_event_registrations.dart';
import 'previews/event/preview_event_delay.dart';
import 'previews/event/preview_presence_marking.dart';
import 'previews/event/preview_my_events.dart';
import 'previews/event/preview_moment_bucket.dart';
import 'previews/event/preview_event_cancel.dart';

// ── Screen Previews — Profile ─────────────────────────────────────────────────
import 'previews/profile/preview_profile.dart';
import 'previews/profile/preview_edit_profile.dart';
import 'previews/profile/preview_digital_id.dart';
import 'previews/profile/preview_settings.dart';
import 'previews/profile/preview_change_password.dart';
import 'previews/profile/preview_notification_prefs.dart';
import 'previews/profile/preview_participation_summary.dart';
import 'previews/profile/preview_public_profile.dart';

// ── Screen Previews — Other ───────────────────────────────────────────────────
import 'previews/badges/preview_my_badges.dart';
import 'previews/notifications/preview_notification_center.dart';
import 'previews/ai_assistant/preview_ai_assistant.dart';
import 'previews/home/preview_leader_quick_actions.dart';
import 'previews/timetable/preview_timetable.dart';
import 'previews/timetable/preview_timetable_sync.dart';
import 'previews/timetable/preview_timetable_webview.dart';
import 'previews/overlays/preview_app_toast.dart';
import 'previews/overlays/preview_application_detail_sheet.dart';
import 'previews/overlays/preview_manage_member_sheet.dart';
import 'previews/overlays/preview_comment_sheet.dart';
import 'previews/overlays/preview_report_sheet.dart';
import 'previews/overlays/preview_suspension_appeal_sheet.dart';
import 'previews/overlays/preview_checkin_overlay.dart';
import 'previews/overlays/preview_confirmation_dialogs.dart';
import 'previews/overlays/preview_pin_confirmation_sheet.dart';
import 'previews/overlays/preview_waitlist_sheet.dart';
import 'previews/overlays/preview_schedule_conflict_sheet.dart';
import 'previews/overlays/preview_class_conflict_sheet.dart';
import 'previews/overlays/preview_venue_picker_sheet.dart';
import 'previews/overlays/preview_badge_detail_sheet.dart';

// ═════════════════════════════════════════════════════════════════════════════
// Root screen
// ═════════════════════════════════════════════════════════════════════════════

class UiCatalogScreen extends StatefulWidget {
  const UiCatalogScreen({super.key});

  @override
  State<UiCatalogScreen> createState() => _UiCatalogScreenState();
}

class _UiCatalogScreenState extends State<UiCatalogScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'UI Catalog',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'debug',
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
      body: Column(
        children: [
          // ── Tab bar ───────────────────────────────────────────────────────
          ColoredBox(
            color: AppColors.white,
            child: Column(
              children: [
                TabBar(
                  controller: _tab,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.black,
                  unselectedLabelColor: AppColors.greyDark,
                  indicatorColor: AppColors.black,
                  indicatorSize: TabBarIndicatorSize.label,
                  dividerColor: Colors.transparent,
                  labelPadding: const EdgeInsets.only(right: 24),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  labelStyle: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  tabs: const [
                    Tab(text: 'Components', height: 42),
                    Tab(text: 'Screens', height: 42),
                  ],
                ),
                Container(height: 1, color: AppColors.grey),
              ],
            ),
          ),
          // ── Content ───────────────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: const [_ComponentsTab(), _ScreensTab()],
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Components tab
// ═════════════════════════════════════════════════════════════════════════════

class _ComponentsTab extends StatelessWidget {
  const _ComponentsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        // ── Foundations ───────────────────────────────────────────────────
        _ComponentGridSection(
          label: 'Foundations',
          items: [
            _ComponentCard(
              label: 'Colours',
              group: 'Token',
              icon: Icons.palette_outlined,
              builder: () => const PreviewColours(),
            ),
            _ComponentCard(
              label: 'Typography',
              group: 'Token',
              icon: Icons.text_fields_rounded,
              builder: () => const PreviewTypography(),
            ),
            _ComponentCard(
              label: 'Spacing',
              group: 'Token',
              icon: Icons.space_bar_rounded,
              builder: () => const PreviewSpacing(),
            ),
            _ComponentCard(
              label: 'Design Book',
              group: 'Reference',
              icon: Icons.auto_stories_outlined,
              builder: () => const PreviewDesignBook(),
            ),
          ],
        ),

        // ── Elements ──────────────────────────────────────────────────────
        _ComponentGridSection(
          label: 'Elements',
          items: [
            _ComponentCard(
              label: 'Buttons',
              group: 'Interactive',
              icon: Icons.smart_button_outlined,
              builder: () => const PreviewButtons(),
            ),
            _ComponentCard(
              label: 'Text Fields',
              group: 'Interactive',
              icon: Icons.edit_note_rounded,
              builder: () => const PreviewTextFields(),
            ),
            _ComponentCard(
              label: 'Chips',
              group: 'Interactive',
              icon: Icons.label_outline,
              builder: () => const PreviewChips(),
            ),
            _ComponentCard(
              label: 'Avatars',
              group: 'Display',
              icon: Icons.account_circle_outlined,
              builder: () => const PreviewAvatars(),
            ),
            _ComponentCard(
              label: 'App Bar',
              group: 'Navigation',
              icon: Icons.web_asset_outlined,
              builder: () => const PreviewAppBar(),
            ),
            _ComponentCard(
              label: 'Floating App Bar',
              group: 'Navigation',
              icon: Icons.filter_none_outlined,
              builder: () => const PreviewFloatingAppBar(),
            ),
            _ComponentCard(
              label: 'States',
              group: 'Display',
              icon: Icons.layers_outlined,
              builder: () => const PreviewStates(),
            ),
          ],
        ),

        // ── Patterns ──────────────────────────────────────────────────────
        _ComponentGridSection(
          label: 'Patterns',
          items: [
            _ComponentCard(
              label: 'Cards',
              group: 'Layout',
              icon: Icons.crop_square_rounded,
              builder: () => const PreviewCards(),
            ),
            _ComponentCard(
              label: 'List Tiles',
              group: 'Layout',
              icon: Icons.format_list_bulleted_rounded,
              builder: () => const PreviewListTiles(),
            ),
            _ComponentCard(
              label: 'Bottom CTA',
              group: 'Navigation',
              icon: Icons.call_to_action_outlined,
              builder: () => const PreviewBottomCta(),
            ),
            _ComponentCard(
              label: 'Overlays',
              group: 'Feedback',
              icon: Icons.picture_in_picture_alt_rounded,
              builder: () => const PreviewOverlays(),
            ),
            _ComponentCard(
              label: 'Delivery Card',
              group: 'Layout',
              icon: Icons.delivery_dining_outlined,
              builder: () => const PreviewDeliveryTrackingCard(),
            ),
          ],
        ),

        // ── Experiments ───────────────────────────────────────────────────
        _ComponentGridSection(
          label: 'Experiments',
          items: [
            _ComponentCard(
              label: 'Design Components',
              group: 'Reference',
              icon: Icons.design_services_outlined,
              builder: () => const PreviewDesignComponents(),
            ),
            _ComponentCard(
              label: 'Gradient Backgrounds',
              group: 'Visual',
              icon: Icons.gradient_rounded,
              builder: () => const PreviewGradientBackgrounds(),
            ),
            _ComponentCard(
              label: 'Pulse Button',
              group: 'Interactive',
              icon: Icons.touch_app_outlined,
              builder: () => const ds.PreviewPulseLoadingButton(),
            ),
          ],
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Screens tab
// ═════════════════════════════════════════════════════════════════════════════

class _ScreensTab extends StatelessWidget {
  const _ScreensTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 48),
      children: [
        _ListSection(
          title: 'Authentication',
          items: [
            _ListItem(
              'Student Login',
              '/login',
              () => const PreviewStudentLogin(),
            ),
            _ListItem(
              'Login (Legacy)',
              '/login — old',
              () => const PreviewLogin(),
            ),
            _ListItem(
              'Registration',
              '/register',
              () => const PreviewRegistration(),
            ),
            _ListItem(
              'Forgot Password',
              '/forgot-password',
              () => const PreviewForgotPassword(),
            ),
            _ListItem(
              '2FA Verification',
              '/verify-otp',
              () => const PreviewTwoFactor(),
            ),
            _ListItem(
              'Maintenance Lockout',
              '/maintenance',
              () => const PreviewMaintenance(),
            ),
          ],
        ),
        _ListSection(
          title: 'Feed & Social',
          items: [
            _ListItem('Feed', '/home — main tab', () => const PreviewFeed()),
            _ListItem(
              'Create Post',
              '/post/create',
              () => const PreviewCreatePost(),
            ),
            _ListItem(
              'Poll Post',
              'interactive mock',
              () => const PreviewPollPost(),
            ),
          ],
        ),
        _ListSection(
          title: 'Club',
          items: [
            _ListItem('Discover', '/discover', () => const PreviewDiscover()),
            _ListItem(
              'Discover Search',
              '/discover/search',
              () => const PreviewDiscoverSearch(),
            ),
            _ListItem(
              'Club Detail',
              '/club/:id',
              () => const PreviewClubDetail(),
            ),
            _ListItem(
              'Apply to Club',
              '/club/:id/apply',
              () => const PreviewClubApply(),
            ),
            _ListItem(
              'Club Members',
              '/club/:id/members',
              () => const PreviewClubMembers(),
            ),
            _ListItem(
              'Club Dashboard',
              '/club/:id/dashboard',
              () => const PreviewClubDashboard(),
            ),
            _ListItem(
              'Club Documents',
              '/club/:id/documents',
              () => const PreviewClubDocuments(),
            ),
            _ListItem(
              'Leader Applications',
              '/club/:id/applications',
              () => const PreviewLeaderApplications(),
            ),
            _ListItem(
              'Leadership Transfer',
              '/club/:id/transfer',
              () => const PreviewLeadershipTransfer(),
            ),
            _ListItem('My Clubs', '/my-clubs', () => const PreviewMyClubs()),
            _ListItem(
              'My Applications',
              '/my-applications',
              () => const PreviewMyApplications(),
            ),
            _ListItem(
              'Club Events',
              '/club/:id/events',
              () => const PreviewClubEvents(),
            ),
            _ListItem(
              'Comment Moderation',
              '/club/:id/moderation',
              () => const PreviewCommentModeration(),
            ),
          ],
        ),
        _ListSection(
          title: 'AI Recommended',
          items: [
            _ListItem(
              'Discover — Event-First Timeline',
              'events first, clubs secondary',
              () => const PreviewDiscoverLayoutEventFirstTimeline(),
            ),
            _ListItem(
              'Discover — Event Filter Rail',
              'quick event pivots by intent',
              () => const PreviewDiscoverLayoutEventFilterRail(),
            ),
            _ListItem(
              'Discover — Event Agenda',
              'date-first event planning flow',
              () => const PreviewDiscoverLayoutEventAgenda(),
            ),
            _ListItem(
              'Discover — Flexible Grouped',
              'event-first grouped flow',
              () => const PreviewDiscoverLayoutGroupedSections(),
            ),
          ],
        ),
        _ListSection(
          title: 'Event',
          items: [
            _ListItem(
              'Event Detail',
              '/event/:id',
              () => const PreviewEventDetail(),
            ),
            _ListItem(
              'Create Event',
              '/event/create',
              () => const PreviewCreateEvent(),
            ),
            _ListItem(
              'QR Check-In Scanner',
              '/event/:id/check-in',
              () => const PreviewCheckInScanner(),
            ),
            _ListItem(
              'Event Registrations',
              '/event/:id/registrations',
              () => const PreviewEventRegistrations(),
            ),
            _ListItem(
              'Event Delay',
              '/event/:id/delay',
              () => const PreviewEventDelay(),
            ),
            _ListItem(
              'Presence Marking',
              '/event/:id/presence',
              () => const PreviewPresenceMarking(),
            ),
            _ListItem('My Events', '/my-events', () => const PreviewMyEvents()),
            _ListItem(
              'Moment Bucket',
              '/event/:id/moments',
              () => const PreviewMomentBucket(),
            ),
            _ListItem(
              'Event Cancel',
              '/event/:id/cancel',
              () => const PreviewEventCancel(),
            ),
          ],
        ),
        _ListSection(
          title: 'Profile',
          items: [
            _ListItem('Profile', '/profile', () => const PreviewProfile()),
            _ListItem(
              'Edit Profile',
              '/profile/edit',
              () => const PreviewEditProfile(),
            ),
            _ListItem(
              'Digital ID',
              '/profile/digital-id',
              () => const PreviewDigitalId(),
            ),
            _ListItem(
              'Settings',
              '/profile/settings',
              () => const PreviewSettings(),
            ),
            _ListItem(
              'Change Password',
              '/profile/change-password',
              () => const PreviewChangePassword(),
            ),
            _ListItem(
              'Notification Preferences',
              '/profile/notification-prefs',
              () => const PreviewNotificationPrefs(),
            ),
            _ListItem(
              'Participation Summary',
              '/profile/participation',
              () => const PreviewParticipationSummary(),
            ),
            _ListItem(
              'Public Profile',
              '/profile/:id',
              () => const PreviewPublicProfile(),
            ),
          ],
        ),
        _ListSection(
          title: 'Badges',
          items: [
            _ListItem(
              'My Badges',
              '/profile/badges',
              () => const PreviewMyBadges(),
            ),
          ],
        ),
        _ListSection(
          title: 'Notifications',
          items: [
            _ListItem(
              'Notification Center',
              '/notifications',
              () => const PreviewNotificationCenter(),
            ),
          ],
        ),
        _ListSection(
          title: 'Overlays & Sheets',
          items: [
            _ListItem(
              'App Toast',
              'error · success · info',
              () => const PreviewAppToast(),
            ),
            _ListItem(
              'Application Detail Sheet',
              'leader review',
              () => const PreviewApplicationDetailSheet(),
            ),
            _ListItem(
              'Manage Member Sheet',
              'role · kick · suspend',
              () => const PreviewManageMemberSheet(),
            ),
            _ListItem(
              'Comment Sheet',
              'post comments',
              () => const PreviewCommentSheet(),
            ),
            _ListItem(
              'Report Sheet',
              'report post or comment',
              () => const PreviewReportSheet(),
            ),
            _ListItem(
              'Suspension Appeal Sheet',
              'appeal suspension',
              () => const PreviewSuspensionAppealSheet(),
            ),
            _ListItem(
              'Check-In Overlay',
              'digital ID scan success',
              () => const PreviewCheckinOverlay(),
            ),
            _ListItem(
              'Confirmation Sheets',
              'leave · delete · sign out · cancel · reject',
              () => const PreviewConfirmationDialogs(),
            ),
            _ListItem(
              'Pin Confirmation Sheet',
              'pin post — manage existing pins',
              () => const PreviewPinConfirmationSheet(),
            ),
            _ListItem(
              'Waitlist Sheet',
              'event waitlist positions',
              () => const PreviewWaitlistSheet(),
            ),
            _ListItem(
              'Schedule Conflict Sheet',
              'overlapping event registration',
              () => const PreviewScheduleConflictSheet(),
            ),
            _ListItem(
              'Class Conflict Sheet',
              'timetable clash on registration',
              () => const PreviewClassConflictSheet(),
            ),
            _ListItem(
              'Venue Picker Sheet',
              'create event — venue selection',
              () => const PreviewVenuePickerSheet(),
            ),
            _ListItem(
              'Badge Detail Sheet',
              'tap badge for details & rarity',
              () => const PreviewBadgeDetailSheet(),
            ),
          ],
        ),
        _ListSection(
          title: 'AI Assistant',
          items: [
            _ListItem(
              'CLUBSO Assistant',
              '/ai-assistant',
              () => const PreviewAiAssistant(),
            ),
          ],
        ),
        _ListSection(
          title: 'Home',
          items: [
            _ListItem(
              'Leader Quick Actions',
              '/home/quick-actions',
              () => const PreviewLeaderQuickActions(),
            ),
          ],
        ),
        _ListSection(
          title: 'Timetable',
          items: [
            _ListItem(
              'My Timetable',
              '/timetable',
              () => const PreviewTimetable(),
            ),
            _ListItem(
              'Timetable Sync',
              '/timetable/sync',
              () => const PreviewTimetableSync(),
            ),
            _ListItem(
              'Timetable Import',
              '/timetable/import',
              () => const PreviewTimetableWebview(),
            ),
          ],
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Component grid section
// ═════════════════════════════════════════════════════════════════════════════

class _ComponentGridSection extends StatelessWidget {
  const _ComponentGridSection({required this.label, required this.items});

  final String label;
  final List<_ComponentCard> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              color: AppColors.greyDark,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              mainAxisExtent: 110,
            ),
            itemCount: items.length,
            itemBuilder: (_, i) => items[i],
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Component card
// ═════════════════════════════════════════════════════════════════════════════

class _ComponentCard extends StatelessWidget {
  const _ComponentCard({
    required this.label,
    required this.group,
    required this.icon,
    required this.builder,
  });

  final String label;
  final String group;
  final IconData icon;
  final Widget Function() builder;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => builder())),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.grey),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon well — visual preview area
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF0F2F4),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(9),
                    topRight: Radius.circular(9),
                  ),
                ),
                child: Center(
                  child: Icon(icon, size: 24, color: AppColors.black),
                ),
              ),
            ),
            // Label
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    group,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 10,
                      color: AppColors.greyDark,
                    ),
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

// ═════════════════════════════════════════════════════════════════════════════
// List section (Screens tab)
// ═════════════════════════════════════════════════════════════════════════════

class _ListSection extends StatelessWidget {
  const _ListSection({required this.title, required this.items});

  final String title;
  final List<_ListItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 10),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              color: AppColors.greyDark,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                items[i],
                if (i < items.length - 1)
                  Container(height: 1, color: AppColors.grey),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// List item (Screens tab)
// ═════════════════════════════════════════════════════════════════════════════

class _ListItem extends StatelessWidget {
  const _ListItem(this.title, this.subtitle, this.builder);

  final String title;
  final String subtitle;
  final Widget Function() builder;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => builder())),
      borderRadius: BorderRadius.circular(9),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
                    subtitle,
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
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.greyDark,
            ),
          ],
        ),
      ),
    );
  }
}
