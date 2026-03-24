import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';
import 'package:clubso/core/widgets/pulse_loading_button.dart';

class PreviewButtons extends StatelessWidget {
  const PreviewButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: dsAppBar('Buttons'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 48),
        children: [
          // ── Principle ────────────────────────────────────────────────────────
          const _PrincipleCard(),

          // ── Visual Hierarchy ─────────────────────────────────────────────────
          const DsSection(
            'Visual Hierarchy',
            rules: [
              'Disabled: use only when the action becomes available later in the same flow',
              'Hidden: use when the action is permanently unavailable for this user/context',
              'Never disable to communicate "no permission" — hide it or explain why',
            ],
          ),
          const _HierarchyStrip(),

          // ── Primary ──────────────────────────────────────────────────────────
          const DsSection(
            'Primary',
            rules: [
              'FilledButton · brand background · white text · StadiumBorder',
              'One per screen — the single highest-priority action',
              'Full-width (height: 52) when used as a bottom CTA',
              'Inner shadow: X=0.5 Y=0.8 Blur=4 F8F9FA@50% — subtle top highlight',
              'Inline (min-size) only in compact layouts: cards, list rows',
              'Label copy is fixed — if the text is too long, shorten it; never let a label stretch the button',
              'Loading state: use PulseLoadingButton — never a static spinner inside a FilledButton',
            ],
          ),
          const _PrimaryCtaStrip(),
          const SizedBox(height: 8),
          DsLightSurface(
            child: DsSpecimenRow(children: [
              const DsSpecimen(
                label: 'Inline default',
                child: _FillButton(
                  label: 'Apply',
                  fillColor: AppColors.brand,
                  inline: true,
                ),
              ),
              const DsSpecimen(
                label: 'Inline disabled',
                child: _FillButton(
                  label: 'Apply',
                  fillColor: AppColors.brand,
                  inline: true,
                  disabled: true,
                ),
              ),
              const DsSpecimen(
                label: 'Pressed',
                child: _FillButton(
                  label: 'Apply',
                  fillColor: AppColors.brandDark,
                  inline: true,
                ),
              ),
              DsSpecimen(
                label: 'With icon',
                child: _FillButton(
                  label: 'Create',
                  fillColor: AppColors.brand,
                  inline: true,
                  icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.white),
                ),
              ),
            ]),
          ),

          // ── Tonal ────────────────────────────────────────────────────────────
          const DsSection(
            'Tonal',
            rules: [
              'FilledButton · brandLight fill · brandDark text · StadiumBorder',
              'Used when a second filled action is needed without competing with the primary',
              'Example: "Save Draft" (tonal) alongside "Publish" (primary)',
              'Never use tonal as the only action — it reads as primary if nothing stronger exists',
              'Do not use for destructive actions — use danger fill instead',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(children: [
              const DsSpecimen(
                label: 'Default',
                child: _FillButton(
                  label: 'Save Draft',
                  fillColor: AppColors.brandLight,
                  textColor: AppColors.brandDark,
                  inline: true,
                ),
              ),
              const DsSpecimen(
                label: 'Disabled',
                child: _FillButton(
                  label: 'Save Draft',
                  fillColor: AppColors.brandLight,
                  textColor: AppColors.brandDark,
                  inline: true,
                  disabled: true,
                ),
              ),
              const DsSpecimen(
                label: 'With icon',
                child: _FillButton(
                  label: 'Save',
                  fillColor: AppColors.brandLight,
                  textColor: AppColors.brandDark,
                  inline: true,
                  icon: Icon(Icons.bookmark_outline_rounded,
                      size: 16, color: AppColors.brandDark),
                ),
              ),
            ]),
          ),

          // ── Secondary ────────────────────────────────────────────────────────
          const DsSection(
            'Secondary',
            rules: [
              'OutlinedButton · brand border + text · transparent fill',
              'Use alongside a primary as the second-priority action',
              'Never stand alone — always paired with a primary or ghost',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(children: [
              DsSpecimen(
                label: 'Default',
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brand,
                    side: const BorderSide(color: AppColors.brand),
                  ),
                  child: const Text('View Details'),
                ),
              ),
              DsSpecimen(
                label: 'Loading',
                child: OutlinedButton(
                  onPressed: null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brand,
                    side: const BorderSide(color: AppColors.brand),
                  ),
                  child: const _Spinner(color: AppColors.brand, label: 'Loading…'),
                ),
              ),
              DsSpecimen(
                label: 'Disabled',
                child: OutlinedButton(
                  onPressed: null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brand,
                    side: const BorderSide(color: AppColors.brand),
                  ),
                  child: const Text('View Details'),
                ),
              ),
              DsSpecimen(
                label: 'Pressed',
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brandDark,
                    side: const BorderSide(color: AppColors.brandDark, width: 1.5),
                  ),
                  child: const Text('View Details'),
                ),
              ),
              DsSpecimen(
                label: 'With icon',
                child: OutlinedButton.icon(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.brand,
                    side: const BorderSide(color: AppColors.brand),
                  ),
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('Share'),
                ),
              ),
            ]),
          ),

          // ── Ghost ────────────────────────────────────────────────────────────
          const DsSection(
            'Ghost',
            rules: [
              'TextButton · no border · no background',
              'Tertiary only: "Forgot password?", "View all", "Skip"',
              'Never the primary or only action on a screen',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(children: [
              DsSpecimen(
                label: 'Default',
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(foregroundColor: AppColors.brand),
                  child: const Text('Forgot password?'),
                ),
              ),
              DsSpecimen(
                label: 'Disabled',
                child: TextButton(
                  onPressed: null,
                  style: TextButton.styleFrom(foregroundColor: AppColors.brand),
                  child: const Text('Forgot password?'),
                ),
              ),
              DsSpecimen(
                label: 'Pressed',
                child: TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(foregroundColor: AppColors.brandDark),
                  child: const Text('Forgot password?'),
                ),
              ),
              DsSpecimen(
                label: 'With icon',
                child: TextButton.icon(
                  onPressed: () {},
                  style: TextButton.styleFrom(foregroundColor: AppColors.brand),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('View all'),
                ),
              ),
            ]),
          ),

          // ── Icon Button ──────────────────────────────────────────────────────
          const DsSection(
            'Icon Button',
            rules: [
              '48×48 minimum tap target enforced by Material — do not reduce',
              'Use for toolbar actions: close, share, back, overflow menu',
              'Icon must be universally recognizable — add Tooltip if ambiguous',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(children: [
              DsSpecimen(
                label: 'Ghost',
                child: IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.close_rounded, color: AppColors.black),
                ),
              ),
              DsSpecimen(
                label: 'Filled',
                child: IconButton.filled(
                  onPressed: () {},
                  icon: const Icon(Icons.add_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.white,
                  ),
                ),
              ),
              DsSpecimen(
                label: 'Outlined',
                child: IconButton.outlined(
                  onPressed: () {},
                  icon: const Icon(Icons.share_outlined),
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.black,
                    side: const BorderSide(color: AppColors.grey),
                  ),
                ),
              ),
              DsSpecimen(
                label: 'Loading',
                child: IconButton(
                  onPressed: null,
                  icon: const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
              ),
              DsSpecimen(
                label: 'Disabled',
                child: IconButton(
                  onPressed: null,
                  icon: const Icon(Icons.close_rounded, color: AppColors.black),
                ),
              ),
            ]),
          ),

          // ── FAB ──────────────────────────────────────────────────────────────
          const DsSection(
            'FAB',
            rules: [
              'FloatingActionButton · brand fill · white icon · elevation 0',
              'One FAB per screen — signals the primary creation action',
              'Position: bottom-right, 16 px from screen edge',
              'Never center-bottom — that position belongs to the CTA bar',
              'Extended FAB when label adds context; collapse to icon-only on scroll',
              'Small FAB (40 px) only for secondary-density surfaces',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(children: [
              DsSpecimen(
                label: 'Regular',
                child: FloatingActionButton(
                  heroTag: 'fab_regular',
                  onPressed: () {},
                  elevation: 0,
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.white,
                  child: const Icon(Icons.add_rounded),
                ),
              ),
              DsSpecimen(
                label: 'Small',
                child: FloatingActionButton.small(
                  heroTag: 'fab_small',
                  onPressed: () {},
                  elevation: 0,
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.white,
                  child: const Icon(Icons.add_rounded),
                ),
              ),
              DsSpecimen(
                label: 'Disabled',
                child: FloatingActionButton(
                  heroTag: 'fab_disabled',
                  onPressed: null,
                  elevation: 0,
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.white,
                  child: const Icon(Icons.add_rounded),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          DsLightSurface(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: FloatingActionButton.extended(
                heroTag: 'fab_extended',
                onPressed: () {},
                elevation: 0,
                backgroundColor: AppColors.brand,
                foregroundColor: AppColors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Create Event',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          // ── Segmented ─────────────────────────────────────────────────────────
          const DsSection(
            'Segmented',
            rules: [
              'Use for filter or sort options within a single view — not navigation',
              'Max 3 segments — label text should be short (1–2 words)',
              'Active pill slides under text — no checkmark, no icon disruption',
              'Selected: brand fill + white bold · Unselected: transparent + black',
              'Single-select only · Full-width pill tray with inner shadow tray',
            ],
          ),
          const _SegmentedDemo(),

          // ── Destructive ──────────────────────────────────────────────────────
          const DsSection(
            'Destructive',
            rules: [
              'FilledButton · danger (#E74C3C) background · white text',
              'Full-width when bottom CTA: Leave Club, Cancel Event, Delete',
              'Always confirm with a modal bottom sheet before executing',
              'Never reachable by a single accidental tap',
            ],
          ),
          _FullWidthStates(
            fillColor: AppColors.danger,
            label: 'Leave Club',
            successText: 'Left club',
            failureText: 'Could not leave',
          ),
          const SizedBox(height: 8),
          DsLightSurface(
            child: DsSpecimenRow(children: [
              const DsSpecimen(
                label: 'Default',
                child: _FillButton(
                  label: 'Leave Club',
                  fillColor: AppColors.danger,
                  inline: true,
                ),
              ),
              const DsSpecimen(
                label: 'Disabled',
                child: _FillButton(
                  label: 'Leave Club',
                  fillColor: AppColors.danger,
                  inline: true,
                  disabled: true,
                ),
              ),
            ]),
          ),

          // ── Pulse CTA ────────────────────────────────────────────────────────
          const DsSection(
            'Pulse CTA',
            rules: [
              'The loading pattern for all primary and destructive FilledButtons',
              'idle → loading: spinner in place of text, fill stays intact',
              'loading → success: fill erases radially, success text revealed below',
              'loading → failure: horizontal shake + error text, auto-resets after 2.5 s',
              'Use for irreversible single-submission actions only (apply, join, leave, submit)',
              'Keep all three labels (text, successText, failureText) short — max 3–4 words each',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PulseLoadingButton(
                  text: 'Apply to Join',
                  successText: 'Request sent',
                  failureText: 'Failed — try again',
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.white,
                  onPressed: () async {
                    await Future.delayed(const Duration(milliseconds: 1200));
                    return true;
                  },
                ),
                const SizedBox(height: 16),
                PulseLoadingButton(
                  text: 'Leave Club',
                  successText: 'Left club',
                  failureText: 'Could not leave',
                  backgroundColor: AppColors.danger,
                  foregroundColor: AppColors.white,
                  onPressed: () async {
                    await Future.delayed(const Duration(milliseconds: 1200));
                    return true;
                  },
                ),
                const SizedBox(height: 16),
                PulseLoadingButton(
                  text: 'Submit (will fail)',
                  successText: 'Submitted',
                  failureText: 'Something went wrong',
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.white,
                  onPressed: () async {
                    await Future.delayed(const Duration(milliseconds: 1200));
                    return false;
                  },
                ),
              ],
            ),
          ),

          // ── Binary CTA ───────────────────────────────────────────────────────
          const DsSection(
            'Binary CTA',
            rules: [
              'Two Pulse CTAs side by side — confirm (brand / danger) · cancel (black)',
              'Equal width split — both Expanded in a Row with 12 px gap',
              'Mutual lock: pressing either blocks the sibling instantly via IgnorePointer',
              'Sibling dims to 40 % opacity while loading — visual feedback that the choice is in-flight',
              'On success: lock stays permanent — decision cannot be reversed',
              'On failure: sibling unlocks and restores after the button auto-resets (2.5 s)',
              'Positive action on the left, negative / cancel on the right — pick one and never invert',
            ],
          ),
          const _BinaryCtaDemo(),
          const SizedBox(height: 8),

          // ── Transition CTA ───────────────────────────────────────────────────
          const DsSection(
            'Transition CTA',
            rules: [
              'Pulse CTA extended — radial screen reveal fires after the fill erases',
              'Origin: button\'s own center → GlobalKey → localToGlobal',
              'PageRouteBuilder · ShaderMask(BlendMode.dstIn) · RadialGradient expanding from origin',
              'Radius: starts 80 px, grows to farthest corner × 2.5 so feathered edge clears screen',
              'Duration: 1800 ms easeOutCubic — long enough for the eye to follow the wipe',
              'Use only for major entry-point transitions: login, onboarding complete',
              'Label copy rule still applies — max 3 words per label',
            ],
          ),
          const _TransitionCtaDemo(),

          // ── Toggle ────────────────────────────────────────────────────────────
          const DsSection(
            'Toggle',
            rules: [
              'Reversible two-state button — unlike Pulse CTA which is one-way',
              'Optimistic: flip the visual immediately on tap, revert on server error',
              'Text toggle: outlined (idle) → filled (active) — Follow / Following',
              'Icon toggle: empty icon → filled icon — like, bookmark, star',
              'Never use PulseLoadingButton for toggles — the erase animation implies finality',
              'Loading spinner shown while server confirms — lock container to widest state to prevent resize',
            ],
          ),
          const _ToggleDemo(),
        ],
      ),
    );
  }
}

// =============================================================================
// Helpers
// =============================================================================

// ─────────────────────────────────────────────────────────────────────────────
// Principle callout
// ─────────────────────────────────────────────────────────────────────────────

class _PrincipleCard extends StatelessWidget {
  const _PrincipleCard();

  @override
  Widget build(BuildContext context) {
    // ClipRRect provides corner radius — BoxDecoration.borderRadius cannot be
    // combined with a non-uniform border (different side colors) in Flutter.
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.black, width: 3),
            top: BorderSide(color: AppColors.grey),
            bottom: BorderSide(color: AppColors.grey),
            right: BorderSide(color: AppColors.grey),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"One action gets the fill."',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
                height: 1.3,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Every other action steps back — outline, text, or icon. '
              'If two FilledButtons exist on the same screen, neither is the primary.',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13,
                color: AppColors.greyDark,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Visual hierarchy ranked list
// ─────────────────────────────────────────────────────────────────────────────

class _HierarchyStrip extends StatelessWidget {
  const _HierarchyStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const _HRow(
            rank: '01',
            button: _FillButton(
              label: 'Primary',
              fillColor: AppColors.brand,
              inline: true,
            ),
            usage: 'Main CTA · one per screen',
          ),
          const _HDivider(),
          const _HRow(
            rank: '02',
            button: _FillButton(
              label: 'Tonal',
              fillColor: AppColors.brandLight,
              textColor: AppColors.brandDark,
              inline: true,
            ),
            usage: 'Second filled · lower visual weight',
          ),
          const _HDivider(),
          _HRow(
            rank: '03',
            button: OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brand,
                side: const BorderSide(color: AppColors.brand),
              ),
              child: const Text('Secondary'),
            ),
            usage: 'Alt action · second priority',
          ),
          const _HDivider(),
          _HRow(
            rank: '04',
            button: TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(foregroundColor: AppColors.brand),
              child: const Text('Ghost'),
            ),
            usage: 'Tertiary · skip / view all',
          ),
          const _HDivider(),
          _HRow(
            rank: '05',
            button: IconButton(
              onPressed: () {},
              icon: const Icon(Icons.more_horiz_rounded, color: AppColors.black),
            ),
            usage: 'Utility · close / overflow',
          ),
        ],
      ),
    );
  }
}

class _HDivider extends StatelessWidget {
  const _HDivider();

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: AppColors.grey);
}

class _HRow extends StatelessWidget {
  const _HRow({
    required this.rank,
    required this.button,
    required this.usage,
  });

  final String rank;
  final Widget button;
  final String usage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              rank,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.greyDark,
              ),
            ),
          ),
          const SizedBox(width: 10),
          button,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              usage,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 12,
                color: AppColors.greyDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Primary CTA full-width strip
// ─────────────────────────────────────────────────────────────────────────────

class _PrimaryCtaStrip extends StatelessWidget {
  const _PrimaryCtaStrip();

  static const _kStateStyle = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: AppColors.greyDark,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'FULL-WIDTH  ·  inner shadow X=0.5 Y=0.8 Blur=4 F8F9FA@50%',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),
          const Text('Default', style: _kStateStyle),
          const SizedBox(height: 6),
          const _FillButton(label: 'Apply to Join', fillColor: AppColors.brand),
          const SizedBox(height: 16),
          const Text('Loading  ·  Pulse CTA', style: _kStateStyle),
          const SizedBox(height: 6),
          PulseLoadingButton(
            text: 'Apply to Join',
            successText: 'Request sent',
            failureText: 'Failed — try again',
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.white,
            onPressed: () async {
              await Future.delayed(const Duration(milliseconds: 1400));
              return true;
            },
          ),
          const SizedBox(height: 16),
          const Text('Disabled', style: _kStateStyle),
          const SizedBox(height: 6),
          const _FillButton(label: 'Apply to Join', fillColor: AppColors.brand, disabled: true),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _FillButton — filled pill button with Figma inner shadow
//
// inline: false (default) → full-width, height 52, fontSize 16.
// inline: true            → padding-driven natural size, fontSize 14.
//
// Inner shadow: X=0.5, Y=0.8, Blur=4, F8F9FA@50%. The shadow source rect sits
// above the canvas top (Y = -12 to Y = 0.8); MaskFilter.blur bleeds the glow
// ~12px inward. ClipRRect confines the result to the pill shape.
// ─────────────────────────────────────────────────────────────────────────────

class _FillButton extends StatelessWidget {
  const _FillButton({
    required this.label,
    required this.fillColor,
    this.textColor = AppColors.white,
    this.disabled = false,
    this.inline = false,
    this.icon,
  });

  final String label;
  final Color fillColor;
  final Color textColor;
  final bool disabled;
  final bool inline;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: inline ? 14.0 : 16.0,
      fontWeight: FontWeight.w600,
      color: textColor,
    );

    Widget content;
    if (icon != null) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon!,
          const SizedBox(width: 6),
          Text(label, style: textStyle),
        ],
      );
    } else {
      content = Text(label, style: textStyle);
    }

    final effectiveColor =
        disabled ? fillColor.withValues(alpha: 0.45) : fillColor;
    final painter = disabled ? null : const _InnerShadowPainter();

    if (inline) {
      // Natural size — ColoredBox sizes to the CustomPaint which sizes to Padding.
      return ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: ColoredBox(
          color: effectiveColor,
          child: CustomPaint(
            painter: painter,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: content,
            ),
          ),
        ),
      );
    }

    // Full-width — Container provides height 52; CustomPaint fills available space.
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        height: 52,
        color: effectiveColor,
        child: CustomPaint(
          painter: painter,
          child: Center(child: content),
        ),
      ),
    );
  }
}

/// Paints the Figma inner shadow: X=0.5, Y=0.8, Blur=4, F8F9FA@50%.
///
/// The source rect is drawn ABOVE the canvas top (Y = -12 to Y = 0.8).
/// MaskFilter.blur (sigma=4) bleeds the glow ~12px downward into the button.
/// The enclosing ClipRRect clips it to the pill shape.
class _InnerShadowPainter extends CustomPainter {
  const _InnerShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0.5, -12, size.width - 0.5, 12.8),
      Paint()
        ..color = const Color(0x80F8F9FA) // F8F9FA at 50%
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );
  }

  @override
  bool shouldRepaint(_InnerShadowPainter _) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Generic full-width state strip (Destructive + future variants)
// ─────────────────────────────────────────────────────────────────────────────

class _FullWidthStates extends StatelessWidget {
  const _FullWidthStates({
    required this.fillColor,
    required this.label,
    required this.successText,
    required this.failureText,
  });

  final Color fillColor;
  final String label;
  final String successText;
  final String failureText;

  static const _kStateStyle = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: AppColors.greyDark,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'FULL-WIDTH  ·  inner shadow X=0.5 Y=0.8 Blur=4 F8F9FA@50%',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),
          const Text('Default', style: _kStateStyle),
          const SizedBox(height: 6),
          _FillButton(label: label, fillColor: fillColor),
          const SizedBox(height: 16),
          const Text('Loading  ·  Pulse CTA', style: _kStateStyle),
          const SizedBox(height: 6),
          PulseLoadingButton(
            text: label,
            successText: successText,
            failureText: failureText,
            backgroundColor: fillColor,
            foregroundColor: AppColors.white,
            onPressed: () async {
              await Future.delayed(const Duration(milliseconds: 1400));
              return true;
            },
          ),
          const SizedBox(height: 16),
          const Text('Disabled', style: _kStateStyle),
          const SizedBox(height: 6),
          _FillButton(label: label, fillColor: fillColor, disabled: true),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Binary CTA demo — two Pulse CTAs side by side with mutual lock
//
// _active tracks which button is loading/succeeded:
//   null          → both idle, both fully interactive
//   'accept'      → accept is active; decline is locked + dimmed
//   'decline'     → decline is active; accept is locked + dimmed
//
// On success the lock stays permanent (decision made).
// On failure the button auto-resets after 2.5 s, so we schedule an unlock
// 2.6 s after onPressed returns false to stay in sync.
// ─────────────────────────────────────────────────────────────────────────────

class _BinaryCtaDemo extends StatefulWidget {
  const _BinaryCtaDemo();

  @override
  State<_BinaryCtaDemo> createState() => _BinaryCtaDemoState();
}

class _BinaryCtaDemoState extends State<_BinaryCtaDemo> {
  // null = neither active; 'accept' / 'decline' = that button is loading or succeeded.
  String? _active;

  bool get _locked => _active != null;

  void _scheduleUnlockAfterFailure() {
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _active = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DsLightSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Accept the offer?',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pressing one locks and dims the other.',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 11,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // ── Accept ──────────────────────────────────────────────────────
              Expanded(
                child: AnimatedOpacity(
                  opacity: _active == 'decline' ? 0.4 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: _locked,
                    child: PulseLoadingButton(
                      text: 'Accept',
                      successText: 'Accepted',
                      failureText: 'Failed',
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.white,
                      onPressed: () async {
                        setState(() => _active = 'accept');
                        await Future.delayed(
                            const Duration(milliseconds: 1400));
                        return true; // lock stays — decision made
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // ── Decline ─────────────────────────────────────────────────────
              Expanded(
                child: AnimatedOpacity(
                  opacity: _active == 'accept' ? 0.4 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: _locked,
                    child: PulseLoadingButton(
                      text: 'Decline',
                      successText: 'Declined',
                      failureText: 'Error',
                      backgroundColor: AppColors.black,
                      foregroundColor: AppColors.white,
                      onPressed: () async {
                        setState(() => _active = 'decline');
                        await Future.delayed(
                            const Duration(milliseconds: 1400));
                        return true; // lock stays — decision made
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ── Failure variant ─────────────────────────────────────────────────
          const Text(
            'Failure path — both unlock after auto-reset',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: IgnorePointer(
                  ignoring: _locked,
                  child: PulseLoadingButton(
                    text: 'Yes, leave',
                    successText: 'Left',
                    failureText: 'Failed',
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.white,
                    onPressed: () async {
                      setState(() => _active = 'accept');
                      await Future.delayed(
                          const Duration(milliseconds: 1400));
                      _scheduleUnlockAfterFailure();
                      return false;
                    },
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: IgnorePointer(
                  ignoring: _locked,
                  child: PulseLoadingButton(
                    text: 'No, stay',
                    successText: 'Staying',
                    failureText: 'Error',
                    backgroundColor: AppColors.black,
                    foregroundColor: AppColors.white,
                    onPressed: () async {
                      setState(() => _active = 'decline');
                      await Future.delayed(
                          const Duration(milliseconds: 1400));
                      _scheduleUnlockAfterFailure();
                      return false;
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Segmented demo
// ─────────────────────────────────────────────────────────────────────────────

class _SegmentedDemo extends StatelessWidget {
  const _SegmentedDemo();

  static const _kLabel = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.greyDark,
  );

  @override
  Widget build(BuildContext context) {
    return DsLightSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('3-segment', style: _kLabel),
          const SizedBox(height: 8),
          const _PillSegmented(segments: ['All', 'Active', 'Past']),
          const SizedBox(height: 20),
          const Text('2-segment', style: _kLabel),
          const SizedBox(height: 8),
          const _PillSegmented(segments: ['Posts', 'Events']),
          const SizedBox(height: 20),
          const Text('Pre-selected middle', style: _kLabel),
          const SizedBox(height: 8),
          const _PillSegmented(
            segments: ['Members', 'Events', 'Posts'],
            initialIndex: 1,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PillSegmented — custom pill segmented control (max 3 segments)
// Full-width tray with inner shadow; brand pill slides under text — no checkmark
// ─────────────────────────────────────────────────────────────────────────────

class _PillSegmented extends StatefulWidget {
  const _PillSegmented({
    required this.segments,
    this.initialIndex = 0,
  });

  final List<String> segments;
  final int initialIndex;

  @override
  State<_PillSegmented> createState() => _PillSegmentedState();
}

class _PillSegmentedState extends State<_PillSegmented> {
  late int _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.segments.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW = constraints.maxWidth;
        final segW = totalW / n;
        const inset = 3.0;

        return SizedBox(
          height: 50,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: AppColors.grey, width: 1),
            ),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  left: _selected * segW + inset,
                  top: inset,
                  bottom: inset,
                  width: segW - inset * 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(n, (i) {
                    final active = i == _selected;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selected = i),
                        behavior: HitTestBehavior.opaque,
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 14,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w500,
                              color:
                                  active ? AppColors.white : AppColors.black,
                            ),
                            child: Text(widget.segments[i]),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Toggle demo — text toggle + icon toggle + bookmark
// ─────────────────────────────────────────────────────────────────────────────

class _ToggleDemo extends StatelessWidget {
  const _ToggleDemo();

  static const _kLabel = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.greyDark,
  );

  @override
  Widget build(BuildContext context) {
    return DsLightSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Text toggle
          const Text('Text toggle — outlined (idle) → filled (active)', style: _kLabel),
          const SizedBox(height: 10),
          const Row(
            children: [
              _TextToggle(initialActive: false),
              SizedBox(width: 12),
              _TextToggle(initialActive: true),
            ],
          ),
          const SizedBox(height: 20),

          // Icon toggle with count
          const Text('Icon toggle — optimistic count update', style: _kLabel),
          const SizedBox(height: 10),
          const Row(
            children: [
              _LikeToggle(initialCount: 24, initialActive: false),
              SizedBox(width: 24),
              _LikeToggle(initialCount: 142, initialActive: true),
            ],
          ),
          const SizedBox(height: 20),

          // Bookmark toggle
          const Text('Icon-only toggle — bookmark', style: _kLabel),
          const SizedBox(height: 6),
          const Row(
            children: [
              _BookmarkToggle(initialActive: false),
              SizedBox(width: 4),
              _BookmarkToggle(initialActive: true),
            ],
          ),
        ],
      ),
    );
  }
}

// Text toggle — Follow / Following
// idle: outlined pill · active: filled pill · brief spinner while confirming
// Size is locked to the widest state ("Following") via an invisible ghost text
// in the Stack — spinner and "Follow" never cause the container to resize.
class _TextToggle extends StatefulWidget {
  const _TextToggle({required this.initialActive});
  final bool initialActive;

  @override
  State<_TextToggle> createState() => _TextToggleState();
}

class _TextToggleState extends State<_TextToggle> {
  late bool _active;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _active = widget.initialActive;
  }

  Future<void> _toggle() async {
    if (_loading) return;
    setState(() {
      _active = !_active;
      _loading = true;
    });
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
    );

    return GestureDetector(
      onTap: _toggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: _active ? AppColors.brand : Colors.transparent,
          border: Border.all(color: AppColors.brand, width: 1.5),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Invisible ghost — always "Following" — reserves the max width
            // so the container never resizes when content changes.
            Opacity(
              opacity: 0,
              child: Text('Following', style: style),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              switchOutCurve: const Interval(0.5, 1.0),
              switchInCurve: const Interval(0.5, 1.0),
              transitionBuilder: (child, anim) =>
                  FadeTransition(opacity: anim, child: child),
              child: _loading
                  ? SizedBox(
                      key: const ValueKey('loading'),
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: _active ? AppColors.white : AppColors.brand,
                      ),
                    )
                  : Text(
                      _active ? 'Following' : 'Follow',
                      key: ValueKey(_active),
                      style: style.copyWith(
                        color: _active ? AppColors.white : AppColors.brand,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// Like toggle — heart icon + count, optimistic update
class _LikeToggle extends StatefulWidget {
  const _LikeToggle({required this.initialCount, required this.initialActive});
  final int initialCount;
  final bool initialActive;

  @override
  State<_LikeToggle> createState() => _LikeToggleState();
}

class _LikeToggleState extends State<_LikeToggle>
    with SingleTickerProviderStateMixin {
  late bool _active;
  late int _count;
  late final AnimationController _scaleController;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _active = widget.initialActive;
    _count = widget.initialCount;
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _scaleController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _active = !_active;
      _count += _active ? 1 : -1;
    });
    _scaleController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _scale,
            builder: (context, child) =>
                Transform.scale(scale: _scale.value, child: child),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              transitionBuilder: (child, anim) =>
                  FadeTransition(opacity: anim, child: child),
              child: Icon(
                _active
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                key: ValueKey(_active),
                size: 22,
                color: _active ? AppColors.danger : AppColors.greyDark,
              ),
            ),
          ),
          const SizedBox(width: 5),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: Text(
              '$_count',
              key: ValueKey(_count),
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.greyDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Bookmark toggle — icon-only
class _BookmarkToggle extends StatefulWidget {
  const _BookmarkToggle({required this.initialActive});
  final bool initialActive;

  @override
  State<_BookmarkToggle> createState() => _BookmarkToggleState();
}

class _BookmarkToggleState extends State<_BookmarkToggle> {
  late bool _active;

  @override
  void initState() {
    super.initState();
    _active = widget.initialActive;
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => setState(() => _active = !_active),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        transitionBuilder: (child, anim) =>
            FadeTransition(opacity: anim, child: child),
        child: Icon(
          _active ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          key: ValueKey(_active),
          color: _active ? AppColors.brand : AppColors.greyDark,
          size: 22,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Transition CTA demo — live interactive specimen
//
// Uses a GlobalKey to capture the button's screen-center position, then fires
// a PageRouteBuilder with a ShaderMask radial reveal originating from that point.
// Navigator.push (not replace) so the user can pop back and replay.
// ─────────────────────────────────────────────────────────────────────────────

class _TransitionCtaDemo extends StatefulWidget {
  const _TransitionCtaDemo();

  @override
  State<_TransitionCtaDemo> createState() => _TransitionCtaDemoState();
}

class _TransitionCtaDemoState extends State<_TransitionCtaDemo> {
  final _buttonKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return DsLightSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tap — watch the radial wipe originate from the button',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 12),
          PulseLoadingButton(
            key: _buttonKey,
            text: 'Log In',
            successText: 'Welcome back',
            failureText: 'Check your details',
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.white,
            onPressed: () async {
              await Future.delayed(const Duration(milliseconds: 1400));
              if (!context.mounted) return false;

              // Derive the button's center in global screen coordinates.
              Offset? buttonCenter;
              final box =
                  _buttonKey.currentContext?.findRenderObject() as RenderBox?;
              if (box != null) {
                final origin = box.localToGlobal(Offset.zero);
                buttonCenter =
                    origin + Offset(box.size.width / 2, box.size.height / 2);
              }

              // Radial reveal from button center to next screen.
              Navigator.of(context).push(
                PageRouteBuilder<void>(
                  pageBuilder: (_, _, _) =>
                      const _TransitionDestination(),
                  transitionsBuilder:
                      (context, animation, _, child) {
                    if (buttonCenter == null) {
                      return FadeTransition(
                          opacity: animation, child: child);
                    }
                    // Capture as final so the type is Offset (non-null)
                    // inside nested closures like shaderCallback.
                    final bc = buttonCenter;
                    final size = MediaQuery.of(context).size;
                    final maxRadius = math.sqrt(
                      math.pow(
                              math.max(bc.dx, size.width - bc.dx),
                              2) +
                          math.pow(
                              math.max(bc.dy, size.height - bc.dy),
                              2),
                    );
                    final radius = Tween<double>(
                      begin: 80.0,
                      end: maxRadius * 2.5,
                    ).evaluate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ));
                    return ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) =>
                          RadialGradient(
                        colors: const [
                          Colors.black,
                          Colors.black,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ).createShader(Rect.fromCircle(
                        center: bc,
                        radius: math.max(radius, 0.1),
                      )),
                      child: child,
                    );
                  },
                  transitionDuration:
                      const Duration(milliseconds: 1800),
                ),
              );

              return true; // hold the erased success state
            },
          ),
        ],
      ),
    );
  }
}

// Destination shown by the Transition CTA demo.
// Has a back button so the catalog remains reachable.
class _TransitionDestination extends StatelessWidget {
  const _TransitionDestination();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 64,
              color: AppColors.brand,
            ),
            const SizedBox(height: 20),
            const Text(
              'Transition complete',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pop back to replay',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 14,
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brand,
                  side: const BorderSide(color: AppColors.brand),
                ),
                child: const Text('Back'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _Spinner — reusable loading row for outline/ghost button children
// ─────────────────────────────────────────────────────────────────────────────

class _Spinner extends StatelessWidget {
  const _Spinner({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }
}
