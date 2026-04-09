/// UI Component Catalogue — Admin Portal Design System Reference.
///
/// All components are rendered with static mock data.
/// No Supabase calls are made at build time. Dialog/action buttons
/// may call providers when pressed — errors are handled gracefully.
library;

import 'package:flutter/material.dart';

import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/core/widgets/app_chips.dart';
import 'package:clubso/core/widgets/app_filled_button.dart';
import 'package:clubso/core/widgets/app_segmented_control.dart';
import 'package:clubso/core/widgets/app_toast.dart';
import 'package:clubso/core/widgets/pulse_loading_button.dart';
import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/models/event_model.dart';
import 'package:clubso/edge/health_score/health_score_result.dart';
import 'package:clubso/edge/venue_engine/event_with_conflict.dart';
import 'package:clubso/edge/venue_engine/venue_engine.dart';
import 'package:clubso/features/admin/analytics/providers/club_health_providers.dart';
import 'package:clubso/features/admin/analytics/widgets/engagement_bar_chart.dart';
import 'package:clubso/features/admin/analytics/widgets/impact_tiles.dart';
import 'package:clubso/features/admin/analytics/widgets/participation_pie_chart.dart';
import 'package:clubso/features/admin/dashboard/widgets/club_governance_modal.dart';
import 'package:clubso/features/admin/dashboard/widgets/club_health_card.dart';
import 'package:clubso/features/admin/dashboard/widgets/conflict_badge.dart';
import 'package:clubso/features/admin/dashboard/widgets/create_announcement_dialog.dart';
import 'package:clubso/features/admin/dashboard/widgets/event_card.dart';
import 'package:clubso/features/admin/dashboard/widgets/moderator_post_card.dart';
import 'package:clubso/features/admin/event_management/widgets/pending_event_card.dart';
import 'package:clubso/features/admin/moderation/presentation/widgets/post_details_dialog.dart';
import 'package:clubso/features/mobile/social/models/models.dart';

// ── Mock data ──────────────────────────────────────────────────────────────────

final _eventNoConflict = EventWithConflict(
  event: EventModel(
    id: 'cat-event-1',
    title: 'Tech Symposium 2026',
    venueId: 'DK3 - Lecture Hall',
    clubId: 'Tech Society',
    clubName: 'Tech Society',
    description: 'Annual technology showcase and networking event for all students.',
    startTime: DateTime(2026, 4, 15, 9, 0),
    endTime: DateTime(2026, 4, 15, 17, 0),
    status: 'pending',
  ),
  conflictResult: ConflictResult.noConflict(),
);

final _eventWithConflict = EventWithConflict(
  event: EventModel(
    id: 'cat-event-2',
    title: 'Cultural Night',
    venueId: 'MPH - Main Hall',
    clubId: 'Cultural Club',
    clubName: 'Cultural Club',
    startTime: DateTime(2026, 4, 16, 18, 0),
    endTime: DateTime(2026, 4, 16, 22, 0),
    status: 'pending',
  ),
  conflictResult: ConflictResult.conflict(
    '"MPH - Main Hall" is already booked from 17:30 to 22:00 by Basketball Club.',
  ),
);

final _eventVenueLocked = EventWithConflict(
  event: EventModel(
    id: 'cat-event-3',
    title: 'Math Workshop',
    venueId: 'Lab B',
    clubId: 'Mathematics Club',
    clubName: 'Mathematics Club',
    startTime: DateTime(2026, 4, 17, 10, 0),
    endTime: DateTime(2026, 4, 17, 12, 0),
    status: 'pending',
  ),
  conflictResult: ConflictResult.venueLocked('Lab B'),
);

final _mockPost = PostModel(
  id: 'cat-post-1',
  postedById: 'user-1',
  clubId: 'sports-club-id',
  postType: PostType.announcement,
  caption:
      'Registration for the Inter-Faculty Sports Day 2026 is now open! Sign up at the registration desk or online through the club portal before 20 April.',
  createdAt: DateTime(2026, 4, 8, 10, 0),
  clubName: 'Sports Club',
  likeCount: 42,
  commentCount: 8,
  isPinned: true,
  moderationStatus: ModerationStatus.clean,
  posterName: 'Ahmad Rashid',
);

final _mockFlaggedPost = PostModel(
  id: 'cat-post-2',
  postedById: 'user-2',
  postType: PostType.update,
  caption:
      'Semester results are now available on the student portal. Please check and report any discrepancies to your faculty office.',
  createdAt: DateTime(2026, 4, 7, 15, 30),
  clubName: 'University Administration',
  likeCount: 156,
  commentCount: 23,
  moderationStatus: ModerationStatus.flaggedByMl,
);

final _atRiskData = AtRiskClubData(
  healthResult: HealthScoreResult(
    clubId: 'cat-club-1',
    clubName: 'Photography Society',
    score: 42.0,
    status: HealthStatus.atRisk,
    trend: HealthTrend.down,
    eventsScore: 35.0,
    membersScore: 55.0,
    postsScore: 20.0,
  ),
  club: ClubModel(
    id: 'cat-club-1',
    name: 'Photography Society',
    category: 'Arts',
    status: 'active',
  ),
  lastEventDate: DateTime(2026, 2, 15),
);

final _ghostData = AtRiskClubData(
  healthResult: HealthScoreResult(
    clubId: 'cat-club-2',
    clubName: 'Origami Club',
    score: 12.0,
    status: HealthStatus.ghost,
    trend: HealthTrend.down,
    eventsScore: 5.0,
    membersScore: 20.0,
    postsScore: 8.0,
  ),
  club: ClubModel(
    id: 'cat-club-2',
    name: 'Origami Club',
    category: 'Arts',
    status: 'active',
  ),
  lastEventDate: DateTime(2025, 11, 10),
);

const _mockEngagement = {
  'Jan': 120,
  'Feb': 145,
  'Mar': 98,
  'Apr': 210,
  'May': 180,
  'Jun': 240,
};

const _mockDistribution = {
  'Academic': 23,
  'Sports': 18,
  'Cultural': 14,
  'Arts': 9,
  'General': 6,
};

// ── Screen ────────────────────────────────────────────────────────────────────

class UiCatalogueScreen extends StatefulWidget {
  const UiCatalogueScreen({super.key});

  @override
  State<UiCatalogueScreen> createState() => _UiCatalogueScreenState();
}

class _UiCatalogueScreenState extends State<UiCatalogueScreen> {
  // Interactive demo state
  String _segmentValue = 'all';
  bool _selectionChipA = true;
  bool _selectionChipB = false;
  bool _filterChipA = true;
  bool _filterChipB = false;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPageHeader(context),
              const SizedBox(height: 40),

              // 1. Buttons & Inputs
              _section('1 — BUTTONS & INPUTS'),
              _buildButtonsSection(),
              const SizedBox(height: 40),

              // 2. Segmented Control
              _section('2 — SEGMENTED CONTROL'),
              _buildSegmentedSection(),
              const SizedBox(height: 40),

              // 3. Chips & Badges
              _section('3 — CHIPS & BADGES'),
              _buildChipsSection(),
              const SizedBox(height: 40),

              // 4. Stat (KPI) Cards
              _section('4 — STAT (KPI) CARDS'),
              _buildStatCardsSection(context),
              const SizedBox(height: 40),

              // 5. Event Cards
              _section('5 — EVENT CARDS'),
              _buildEventCardsSection(),
              const SizedBox(height: 40),

              // 6. Pending Event Cards
              _section('6 — PENDING EVENT CARDS'),
              _buildPendingEventCardsSection(),
              const SizedBox(height: 40),

              // 7. Club Health Cards
              _section('7 — CLUB HEALTH CARDS'),
              _buildClubHealthSection(),
              const SizedBox(height: 40),

              // 8. Moderator Post Cards
              _section('8 — MODERATOR POST CARDS'),
              _buildModeratorPostSection(),
              const SizedBox(height: 40),

              // 9. Conflict Badges
              _section('9 — CONFLICT BADGES'),
              _buildConflictBadgesSection(),
              const SizedBox(height: 40),

              // 10. Charts
              _section('10 — CHARTS & DATA VIZ'),
              _buildChartsSection(),
              const SizedBox(height: 40),

              // 11. Dialogs & Modals
              _section('11 — DIALOGS & MODALS'),
              _buildDialogsSection(context),
              const SizedBox(height: 40),

              // 12. Toast Notifications
              _section('12 — TOAST NOTIFICATIONS'),
              _buildToastSection(context),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  // ── Page header ──────────────────────────────────────────────────────────────

  Widget _buildPageHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'UI Component Catalogue',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${_kComponents.length} components · all rendered with static mock data',
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }

  // ── Section helpers ──────────────────────────────────────────────────────────

  Widget _section(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: AppColors.brand,
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: child,
    );
  }

  Widget _divider() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Divider(
      height: 1,
      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.12),
    ),
  );

  // ── 1. Buttons & Inputs ──────────────────────────────────────────────────────

  Widget _buildButtonsSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('AppFilledButton — full width (brand)'),
          SizedBox(
            width: 320,
            child: AppFilledButton(
              onPressed: () {},
              child: const Text('Primary Action'),
            ),
          ),
          _divider(),

          _label('AppFilledButton — full width (disabled)'),
          const SizedBox(
            width: 320,
            child: AppFilledButton(
              onPressed: null,
              child: Text('Disabled'),
            ),
          ),
          _divider(),

          _label('AppFilledButton — inline (success)'),
          AppFilledButton(
            onPressed: () {},
            backgroundColor: AppColors.success,
            inline: true,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 16),
                SizedBox(width: 6),
                Text('Approve'),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const SizedBox(height: 12),

          _label('AppFilledButton — inline (danger)'),
          AppFilledButton(
            onPressed: () {},
            backgroundColor: AppColors.danger,
            inline: true,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.close_rounded, size: 16),
                SizedBox(width: 6),
                Text('Reject'),
              ],
            ),
          ),
          _divider(),

          _label('PulseLoadingButton — tap to animate'),
          SizedBox(
            width: 320,
            child: PulseLoadingButton(
              text: 'Submit Application',
              successText: 'Application Sent!',
              failureText: 'Failed — try again',
              onPressed: () async {
                await Future.delayed(const Duration(milliseconds: 1500));
                return true;
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. Segmented Control ─────────────────────────────────────────────────────

  Widget _buildSegmentedSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('AppSegmentedControl<String> — interactive'),
          SizedBox(
            width: 360,
            child: AppSegmentedControl<String>(
              segments: const {
                'all': 'All',
                'active': 'Active',
                'archived': 'Archived',
              },
              selectedValue: _segmentValue,
              onChanged: (v) => setState(() => _segmentValue = v),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Selected: $_segmentValue',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. Chips & Badges ────────────────────────────────────────────────────────

  Widget _buildChipsSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('SelectionChip — pill, multi-select (interactive)'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SelectionChip(
                label: 'Technology',
                selected: _selectionChipA,
                onTap: () => setState(() => _selectionChipA = !_selectionChipA),
              ),
              SelectionChip(
                label: 'Photography',
                selected: _selectionChipB,
                onTap: () => setState(() => _selectionChipB = !_selectionChipB),
              ),
              SelectionChip(label: 'Sports', selected: false, onTap: () {}),
            ],
          ),
          _divider(),

          _label('FilterChipDs — square, dark variant (interactive)'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipDs(
                label: 'All',
                selected: _filterChipA,
                onTap: () => setState(() => _filterChipA = !_filterChipA),
                dark: true,
              ),
              FilterChipDs(
                label: 'Academic',
                selected: _filterChipB,
                onTap: () => setState(() => _filterChipB = !_filterChipB),
                dark: true,
              ),
              FilterChipDs(label: 'Sports', selected: false, onTap: () {}, dark: true),
            ],
          ),
          _divider(),

          _label('FilterChipDs — light variant'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipDs(label: 'Active', selected: true, onTap: () {}),
              FilterChipDs(label: 'Pending', selected: false, onTap: () {}),
              FilterChipDs(label: 'Suspended', selected: false, onTap: () {}),
            ],
          ),
        ],
      ),
    );
  }

  // ── 4. Stat (KPI) Cards ──────────────────────────────────────────────────────

  Widget _buildStatCardsSection(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _KpiCardMock(
            icon: Icons.groups_rounded,
            value: '41',
            label: 'Total Clubs',
            accentColor: AppColors.brand,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _KpiCardMock(
            icon: Icons.event_note_rounded,
            value: '7',
            label: 'Pending Events',
            accentColor: AppColors.warning,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _KpiCardMock(
            icon: Icons.school_rounded,
            value: '3.2k',
            label: 'Total Students',
            accentColor: AppColors.info,
          ),
        ),
      ],
    );
  }

  // ── 5. Event Cards ───────────────────────────────────────────────────────────

  Widget _buildEventCardsSection() {
    return Column(
      children: [
        _label('EventCard — no conflict (green accent)'),
        EventCard(
          eventWithConflict: _eventNoConflict,
          onApprove: () {},
          onReject: () {},
        ),
        const SizedBox(height: 16),
        _label('EventCard — with scheduling conflict (red accent)'),
        EventCard(
          eventWithConflict: _eventWithConflict,
          onApprove: () {},
          onReject: () {},
        ),
        const SizedBox(height: 16),
        _label('EventCard — venue locked (amber conflict)'),
        EventCard(
          eventWithConflict: _eventVenueLocked,
          onApprove: () {},
          onReject: () {},
        ),
      ],
    );
  }

  // ── 6. Pending Event Cards ───────────────────────────────────────────────────

  Widget _buildPendingEventCardsSection() {
    return Column(
      children: [
        _label('PendingEventCard — PENDING REVIEW chip'),
        PendingEventCard(
          eventWithConflict: _eventNoConflict,
          onApprove: () {},
          onReject: () {},
        ),
        const SizedBox(height: 16),
        _label('PendingEventCard — CONFLICT RISK chip + conflict banner'),
        PendingEventCard(
          eventWithConflict: _eventWithConflict,
          onApprove: () {},
          onReject: () {},
          isConflictRisk: true,
        ),
      ],
    );
  }

  // ── 7. Club Health Cards ─────────────────────────────────────────────────────

  Widget _buildClubHealthSection() {
    return Column(
      children: [
        _label('ClubHealthCard — At Risk (amber, 42/100)'),
        ClubHealthCard(club: _atRiskData),
        const SizedBox(height: 12),
        _label('ClubHealthCard — Ghost (red, 12/100)'),
        ClubHealthCard(club: _ghostData),
      ],
    );
  }

  // ── 8. Moderator Post Cards ──────────────────────────────────────────────────

  Widget _buildModeratorPostSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('ModeratorPostCard — pinned + clean (Sports Club)'),
        ModeratorPostCard(
          post: _mockPost,
          onTrace: () {},
          onTakeDown: () {},
          onUnpin: () {},
        ),
        const SizedBox(height: 12),
        _label('ModeratorPostCard — ML flagged + university announcement (retire button visible)'),
        ModeratorPostCard(
          post: _mockFlaggedPost,
          onTrace: () {},
          onTakeDown: () {},
          onDelete: () {},
        ),
      ],
    );
  }

  // ── 9. Conflict Badges ───────────────────────────────────────────────────────

  Widget _buildConflictBadgesSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('ConflictBadge — clear (green)'),
          const ConflictBadge(
            hasConflict: false,
            message: 'No conflicts detected.',
          ),
          _divider(),

          _label('ConflictBadge — conflict (red)'),
          const ConflictBadge(
            hasConflict: true,
            message: '"DK3" is already booked from 09:00 to 17:00 by Tech Society.',
          ),
          _divider(),

          _label('ConflictBadge — buffer conflict (red + amber tag)'),
          const ConflictBadge(
            hasConflict: true,
            message: 'Event starts within 15-minute buffer of "Welcome Night" at MPH.',
            isBufferConflict: true,
          ),
          _divider(),

          _label('ConflictBadge — venue locked (amber)'),
          ConflictBadge(
            hasConflict: true,
            message: 'VENUE_LOCKED: Lab B is under scheduled maintenance until 30 April 2026.',
            isVenueLocked: true,
          ),
        ],
      ),
    );
  }

  // ── 10. Charts ───────────────────────────────────────────────────────────────

  Widget _buildChartsSection() {
    return Column(
      children: [
        _label('ImpactTiles — KPI row (3 columns)'),
        const ImpactTiles(
          totalStudentHours: 4820,
          avgSuccessRate: 78,
          topClubName: 'Tech Society',
          topClubScore: 92,
        ),
        const SizedBox(height: 24),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('EngagementBarChart — spline line chart'),
                  const EngagementBarChart(monthlyAttendance: _mockEngagement),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('ParticipationPieChart — donut with legend'),
                  const ParticipationPieChart(distribution: _mockDistribution),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── 11. Dialogs & Modals ─────────────────────────────────────────────────────

  Widget _buildDialogsSection(BuildContext context) {
    return _sectionCard(
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _DialogButton(
            label: 'CreateAnnouncementDialog',
            icon: Icons.campaign_rounded,
            color: AppColors.info,
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const CreateAnnouncementDialog(),
            ),
          ),
          _DialogButton(
            label: 'ClubGovernanceModal',
            icon: Icons.admin_panel_settings_rounded,
            color: AppColors.warning,
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => ClubGovernanceModal(data: _atRiskData),
            ),
          ),
          _DialogButton(
            label: 'PostDetailsDialog',
            icon: Icons.open_in_full_rounded,
            color: AppColors.brand,
            onTap: () => showPostDetailsDialog(context, _mockPost),
          ),
        ],
      ),
    );
  }

  // ── 12. Toast Notifications ──────────────────────────────────────────────────

  Widget _buildToastSection(BuildContext context) {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('AppToast — slides in from top, auto-dismisses in 2.6s'),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _ToastButton(
                label: 'Error toast',
                color: AppColors.danger,
                icon: Icons.error_outline,
                onTap: () => AppToast.showError(context, 'Something went wrong. Please try again.'),
              ),
              _ToastButton(
                label: 'Success toast',
                color: AppColors.success,
                icon: Icons.check_circle_outline,
                onTap: () => AppToast.showSuccess(context, 'Changes saved successfully.'),
              ),
              _ToastButton(
                label: 'Info toast',
                color: AppColors.info,
                icon: Icons.info_outline,
                onTap: () => AppToast.showInfo(context, 'Venue conflict check complete.'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Component count constant ──────────────────────────────────────────────────

const _kComponents = [
  'AppFilledButton (full, brand)',
  'AppFilledButton (full, disabled)',
  'AppFilledButton (inline, success)',
  'AppFilledButton (inline, danger)',
  'PulseLoadingButton',
  'AppSegmentedControl',
  'SelectionChip',
  'FilterChipDs (dark)',
  'FilterChipDs (light)',
  'Stat / KPI Card',
  'EventCard (no conflict)',
  'EventCard (conflict)',
  'EventCard (venue locked)',
  'PendingEventCard (pending)',
  'PendingEventCard (conflict risk)',
  'ClubHealthCard (at risk)',
  'ClubHealthCard (ghost)',
  'ModeratorPostCard (pinned)',
  'ModeratorPostCard (ML flagged)',
  'ConflictBadge (clear)',
  'ConflictBadge (conflict)',
  'ConflictBadge (buffer)',
  'ConflictBadge (locked)',
  'ImpactTiles',
  'EngagementBarChart',
  'ParticipationPieChart',
  'CreateAnnouncementDialog',
  'ClubGovernanceModal',
  'PostDetailsDialog',
  'AppToast (error)',
  'AppToast (success)',
  'AppToast (info)',
];

// ── Local helper widgets ──────────────────────────────────────────────────────

class _KpiCardMock extends StatelessWidget {
  const _KpiCardMock({
    required this.icon,
    required this.value,
    required this.label,
    required this.accentColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.5)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ToastButton extends StatelessWidget {
  const _ToastButton({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.12),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}
