import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';

class PreviewBottomCta extends StatelessWidget {
  const PreviewBottomCta({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: dsAppBar('Bottom CTA'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
        children: [
          // ── The Principle ─────────────────────────────────────────────────
          const DsSection(
            'Intentional Screen Design',
            rules: [
              'Before designing any screen, answer: "Why is the user here?"',
              'The answer becomes the CTA label — a verb phrase, always visible',
              'One screen, one primary action — never compete for attention',
            ],
          ),
          const _PrincipleCard(),
          const SizedBox(height: 32),

          // ── Screen → CTA Map ──────────────────────────────────────────────
          const DsSection(
            'Screen → CTA Map',
            rules: [
              'Every CLUBSO screen below maps to a single declared user intent',
              'The CTA label must answer "what am I here to do?" in plain language',
            ],
          ),
          const _CtaMapTable(),
          const SizedBox(height: 32),

          // ── Screen Anatomy ────────────────────────────────────────────────
          const DsSection(
            'Screen Anatomy',
            rules: [
              'CTA bar is pinned via Scaffold.bottomNavigationBar — never Stack',
              'Button fills full width: minimumSize: Size(double.infinity, 52)',
              'SafeArea + EdgeInsets.fromLTRB(16, 8, 16, 12) wraps the button',
            ],
          ),

          // 2 × 2 grid of mini screen mocks
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ScreenExample(
                  title: 'Club Detail',
                  intent: 'I want to join this club',
                  ctaLabel: 'Apply to Join',
                  content: const _ClubDetailContent(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ScreenExample(
                  title: 'Event Detail',
                  intent: 'I want to attend this event',
                  ctaLabel: 'Register for Event',
                  content: const _EventDetailContent(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ScreenExample(
                  title: 'Club Apply',
                  intent: 'I want to send my application',
                  ctaLabel: 'Submit Application',
                  content: const _ApplyFormContent(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ScreenExample(
                  title: 'Cancel Event',
                  intent: 'I need to cancel this event',
                  ctaLabel: 'Cancel Event',
                  ctaColor: AppColors.danger,
                  ctaTextColor: AppColors.white,
                  content: const _CancelContent(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // ── Button States ─────────────────────────────────────────────────
          const DsSection(
            'Button States',
            rules: [
              '52px height · StadiumBorder · minimumSize: Size(double.infinity, 52)',
              'Loading: replace label with spinner + in-progress text, onPressed: null',
              'Disabled: onPressed: null — opacity handled by theme automatically',
            ],
          ),
          _stateRow('Standard', _ctaButton(label: 'Apply to Join')),
          const SizedBox(height: 10),
          _stateRow('Loading', _ctaButton(label: 'Applying…', loading: true)),
          const SizedBox(height: 10),
          _stateRow('Disabled', _ctaButton(label: 'Apply to Join', disabled: true)),
          const SizedBox(height: 10),
          _stateRow(
            'Destructive',
            _ctaButton(
              label: 'Cancel Event',
              color: AppColors.danger,
              textColor: AppColors.white,
            ),
          ),
          const SizedBox(height: 10),
          _stateRow(
            'Destructive Loading',
            _ctaButton(
              label: 'Cancelling…',
              color: AppColors.danger,
              textColor: AppColors.white,
              loading: true,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _stateRow(String label, Widget button) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.greyDark,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(10),
          ),
          child: button,
        ),
      ],
    );
  }

  static Widget _ctaButton({
    required String label,
    Color color = AppColors.brand,
    Color textColor = AppColors.black,
    bool loading = false,
    bool disabled = false,
  }) {
    return FilledButton(
      onPressed: (loading || disabled) ? null : () {},
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor,
        disabledBackgroundColor: color.withValues(alpha: 0.4),
        disabledForegroundColor: textColor.withValues(alpha: 0.5),
        minimumSize: const Size(double.infinity, 52),
        shape: const StadiumBorder(),
      ),
      child: loading
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: textColor,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ],
            )
          : Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Principle card — bold typographic statement of the rule
// ─────────────────────────────────────────────────────────────────────────────

class _PrincipleCard extends StatelessWidget {
  const _PrincipleCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          left: BorderSide(color: AppColors.black, width: 3),
          top: BorderSide(color: AppColors.grey),
          bottom: BorderSide(color: AppColors.grey),
          right: BorderSide(color: AppColors.grey),
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '"Why is the user here?"',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.black,
              height: 1.2,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Ask this before designing any screen. The answer '
            'is always a single verb — join, register, submit, publish. '
            'That verb becomes the CTA. It lives at the bottom, '
            'full width, always visible. The user never has to hunt for '
            'what they came to do.',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 13,
              color: AppColors.greyDark,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen → CTA mapping table
// ─────────────────────────────────────────────────────────────────────────────

class _CtaMapTable extends StatelessWidget {
  const _CtaMapTable();

  static const _rows = [
    _MapRow('Club Detail', 'New student discovering a club', 'Apply to Join', false),
    _MapRow('Event Detail', 'Student viewing an event listing', 'Register for Event', false),
    _MapRow('Club Apply', 'Student filling in their application', 'Submit Application', false),
    _MapRow('Create Event', 'Club leader setting up an event', 'Publish Event', false),
    _MapRow('Check-In', 'Leader scanning attendees at the door', 'Open Scanner', false),
    _MapRow('Presence Marking', 'Leader confirming volunteer attendance', 'Mark as Present', false),
    _MapRow('Leadership Transfer', 'President handing over their role', 'Transfer Leadership', true),
    _MapRow('Cancel Event', 'Leader cancelling a published event', 'Cancel Event', true),
    _MapRow('Leave Club', 'Member choosing to exit a club', 'Leave Club', true),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Header row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.grey,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(9),
                topRight: Radius.circular(9),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'SCREEN',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'USER INTENT',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'CTA LABEL',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Data rows
          for (int i = 0; i < _rows.length; i++) ...[
            Container(height: 1, color: AppColors.grey),
            _MapRowWidget(row: _rows[i]),
          ],
        ],
      ),
    );
  }
}

class _MapRow {
  const _MapRow(this.screen, this.intent, this.cta, this.destructive);
  final String screen;
  final String intent;
  final String cta;
  final bool destructive;
}

class _MapRowWidget extends StatelessWidget {
  const _MapRowWidget({required this.row});
  final _MapRow row;

  @override
  Widget build(BuildContext context) {
    final ctaColor = row.destructive ? AppColors.danger : AppColors.brand;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              row.screen,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              row.intent,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 11,
                color: AppColors.greyDark,
                height: 1.4,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: ctaColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                row.cta,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: row.destructive ? AppColors.danger : AppColors.brandDark,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Mini screen example — labeled mock with CTA bar
// ─────────────────────────────────────────────────────────────────────────────

class _ScreenExample extends StatelessWidget {
  const _ScreenExample({
    required this.title,
    required this.intent,
    required this.ctaLabel,
    required this.content,
    this.ctaColor = AppColors.brand,
    this.ctaTextColor = AppColors.black,
  });

  final String title;
  final String intent;
  final String ctaLabel;
  final Widget content;
  final Color ctaColor;
  final Color ctaTextColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mini screen mock
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 230,
            decoration: BoxDecoration(
              color: AppColors.white,
              border: Border.all(color: AppColors.grey),
            ),
            child: Column(
              children: [
                // Mock app bar
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border(
                      bottom: BorderSide(color: AppColors.grey),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.arrow_back_ios_rounded,
                        size: 11,
                        color: AppColors.black,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                // Screen content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: content,
                  ),
                ),
                // CTA bar — this is the pattern: always here, always visible
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border(top: BorderSide(color: AppColors.grey)),
                  ),
                  padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
                  child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      backgroundColor: ctaColor,
                      foregroundColor: ctaTextColor,
                      // ↓ the rule: full width, always
                      minimumSize: const Size(double.infinity, 36),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      ctaLabel,
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ctaTextColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Label + intent
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '"$intent"',
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 10,
            color: AppColors.greyDark,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen content skeletons — contextual, recognisable
// ─────────────────────────────────────────────────────────────────────────────

// Generic skeleton helpers
class _Bone extends StatelessWidget {
  const _Bone({required this.width, this.height = 8, this.dark = false});
  final double width;
  final double height;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: dark ? AppColors.black : AppColors.grey,
          borderRadius: BorderRadius.circular(3),
        ),
      );
}

class _WideBone extends StatelessWidget {
  const _WideBone({this.height = 8});
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.grey,
          borderRadius: BorderRadius.circular(3),
        ),
      );
}

// Club Detail — banner + name + category + description + stats
class _ClubDetailContent extends StatelessWidget {
  const _ClubDetailContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Club banner
        Container(
          height: 44,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.grey,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 8),
        const _Bone(width: 90, height: 10, dark: true),
        const SizedBox(height: 4),
        const _Bone(width: 54, height: 7),
        const SizedBox(height: 8),
        const _WideBone(),
        const SizedBox(height: 4),
        const _Bone(width: 110),
        const SizedBox(height: 10),
        Row(
          children: const [
            _Bone(width: 44, height: 7),
            SizedBox(width: 10),
            _Bone(width: 36, height: 7),
            SizedBox(width: 10),
            _Bone(width: 40, height: 7),
          ],
        ),
      ],
    );
  }
}

// Event Detail — date chip + title + location + time + capacity
class _EventDetailContent extends StatelessWidget {
  const _EventDetailContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.grey,
            borderRadius: BorderRadius.circular(4),
          ),
          child: const _Bone(width: 52, height: 7),
        ),
        const SizedBox(height: 6),
        const _Bone(width: 120, height: 11, dark: true),
        const SizedBox(height: 3),
        const _Bone(width: 80, height: 11, dark: true),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.location_on_outlined,
                size: 10, color: AppColors.greyDark),
            const SizedBox(width: 3),
            const _Bone(width: 80),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const Icon(Icons.access_time_outlined,
                size: 10, color: AppColors.greyDark),
            const SizedBox(width: 3),
            const _Bone(width: 60),
          ],
        ),
        const SizedBox(height: 10),
        const _WideBone(height: 4),
        const SizedBox(height: 3),
        const _Bone(width: 70, height: 6),
      ],
    );
  }
}

// Apply Form — prompt + text area
class _ApplyFormContent extends StatelessWidget {
  const _ApplyFormContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Bone(width: 100, height: 9, dark: true),
        const SizedBox(height: 4),
        const _WideBone(height: 7),
        const SizedBox(height: 3),
        const _Bone(width: 90, height: 7),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.grey),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _WideBone(height: 6),
                SizedBox(height: 4),
                _Bone(width: 80, height: 6),
                SizedBox(height: 4),
                _WideBone(height: 6),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// Cancel Event — warning state
class _CancelContent extends StatelessWidget {
  const _CancelContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.06),
            border: Border.all(
              color: AppColors.danger.withValues(alpha: 0.2),
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  size: 12, color: AppColors.danger),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    _Bone(width: 90, height: 7),
                    SizedBox(height: 3),
                    _WideBone(height: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const _Bone(width: 110, height: 9, dark: true),
        const SizedBox(height: 6),
        const _WideBone(),
        const SizedBox(height: 4),
        const _Bone(width: 100),
        const SizedBox(height: 10),
        const _WideBone(),
        const SizedBox(height: 4),
        const _Bone(width: 70),
      ],
    );
  }
}
