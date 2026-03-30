import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import 'ds_helpers.dart';
import '../club/preview_my_applications.dart';

// ── Shared title text style ────────────────────────────────────────────────────
// 16sp · w600 · black — applied to every AppBar title in the app.
const _kTitleStyle = TextStyle(
  fontFamily: AppTypography.fontFamily,
  fontSize: 16,
  fontWeight: FontWeight.w600,
  color: AppColors.black,
);

// ── Phone-chrome clip ─────────────────────────────────────────────────────────
// Clips an AppBar mock to a rounded rect at exact AppBar height (56 dp).
Widget _chrome(Widget appBar, {double height = 56}) => ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(height: height, child: appBar),
    );

// ── Small uppercase variant label ─────────────────────────────────────────────
Widget _label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: AppColors.greyDark,
          letterSpacing: 0.5,
        ),
      ),
    );

// ── Preview link row ──────────────────────────────────────────────────────────
// Tappable row that opens a full-screen preview — used when a full screen is
// needed to properly evaluate the pattern (e.g. collapsing hero, scroll shadow).
class _PreviewLink extends StatelessWidget {
  const _PreviewLink({
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.grey),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.greyDark,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class PreviewAppBar extends StatelessWidget {
  const PreviewAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: dsAppBar('AppBar'),
      backgroundColor: AppColors.white,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Section 1: Standard ──────────────────────────────────────────────
          const DsSection(
            'Standard',
            rules: [
              'elevation: 0 at rest · scrolledUnderElevation: 1 on scroll',
              'backgroundColor: AppColors.white · foregroundColor: AppColors.black',
              'Title: 16sp · w600 · centerTitle: true — always centred on every screen',
              'Back icon: Icons.arrow_back · size 18 · AppColors.black',
              'Max 2 icon actions — IconButton only, size 20',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('Back + Title'),
                _chrome(
                  AppBar(
                    title: const Text('Club Detail', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    leading: const Icon(
                      Icons.arrow_back,
                      size: 18,
                      color: AppColors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _label('Back + Title + 1 action'),
                _chrome(
                  AppBar(
                    title: const Text('Notification Centre', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    leading: const Icon(
                      Icons.arrow_back,
                      size: 18,
                      color: AppColors.black,
                    ),
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.done_all_rounded, size: 20),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _label('Back + Title + 2 actions'),
                _chrome(
                  AppBar(
                    title: const Text('Event Detail', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    leading: const Icon(
                      Icons.arrow_back,
                      size: 18,
                      color: AppColors.black,
                    ),
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.share_outlined, size: 20),
                        onPressed: () {},
                      ),
                      IconButton(
                        icon: const Icon(Icons.bookmark_border, size: 20),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Section 2: Auth / Step Flows ─────────────────────────────────────
          const DsSection(
            'Auth / Step Flows',
            rules: [
              'No back arrow on forward-only step flows (registration, OTP)',
              'Back arrow present when the screen is freely dismissible',
              'Title remains 16sp · w600 · centred — same as every other screen',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('No back — step flow'),
                _chrome(
                  AppBar(
                    title: const Text('Verify Email', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    automaticallyImplyLeading: false,
                  ),
                ),
                const SizedBox(height: 16),
                _label('With back — dismissible'),
                _chrome(
                  AppBar(
                    title: const Text('Reset Password', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    leading: const Icon(
                      Icons.arrow_back,
                      size: 18,
                      color: AppColors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Section 3: Text Action (Submit Flows) ───────────────────────────
          const DsSection(
            'Text Action',
            rules: [
              'TextButton in actions — label only, no icon · AppColors.brand at 15sp w600',
              'Disabled: color AppColors.grey (not hidden) when form is empty/invalid',
              'Leading: Icons.close_rounded size 20 — modal dismiss, not navigation back',
              'Used for: Create Post · Create Event · Edit Profile',
              'Never mix TextButton and IconButton in the same actions list',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('Enabled'),
                _chrome(
                  AppBar(
                    title: const Text('Create Post', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    leading: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: AppColors.black,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {},
                        child: const Text(
                          'Post',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brand,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _label('Disabled (empty form)'),
                _chrome(
                  AppBar(
                    title: const Text('Create Post', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    leading: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: AppColors.black,
                    ),
                    actions: [
                      TextButton(
                        onPressed: null,
                        child: const Text(
                          'Post',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Section 4: Branded Title ─────────────────────────────────────────
          const DsSection(
            'Branded Title',
            rules: [
              'AI context: Row with mainAxisSize.min — avatar r14 + text centred as a unit',
              'Tab screens: same 16sp · w600 title as every other bar — no uppercase or letter-spacing',
              'Neither variant has a back arrow — both are top-level destinations',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('AI Assistant'),
                _chrome(
                  AppBar(
                    title: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.brandLight,
                          child: Icon(
                            Icons.smart_toy_outlined,
                            size: 16,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('CLUBSO Assistant', style: _kTitleStyle),
                      ],
                    ),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    automaticallyImplyLeading: false,
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _label('No back (Profile tab)'),
                _chrome(
                  AppBar(
                    title: const Text('Profile', style: _kTitleStyle),
                    centerTitle: true,
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.black,
                    elevation: 0,
                    automaticallyImplyLeading: false,
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.history_rounded, size: 20),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Section 5: Collapsing Hero ────────────────────────────────────────
          const DsSection(
            'Collapsing Hero',
            rules: [
              'SliverAppBar · expandedHeight 220 · pinned: true in CustomScrollView',
              'Collapsed title: 16sp · w600 · white · centerTitle: true',
              'FlexibleSpaceBar title: 14sp · w600 · white · text-shadow blurRadius 4 · centerTitle: true',
              'Image bg: CachedNetworkImage + Colors.black26 darken blend for legibility',
              'No-image fallback: brandDark solid fill',
              'Gradient variant: category color → lighter tint + category icon centered',
              'forceElevated: innerBoxIsScrolled — shadow only when tab content scrolls under',
            ],
          ),

          // ── Section 6: Scrolled-Under ─────────────────────────────────────────
          const DsSection(
            'Scrolled-Under',
            rules: [
              'scrolledUnderElevation: 1 · elevation: 0 at rest',
              'Shadow appears automatically once content scrolls beneath the bar',
              'Used on all standard back-arrow screens (not sliver screens)',
            ],
          ),
          Builder(
            builder: (context) => DsLightSurface(
              child: _PreviewLink(
                label: 'My Applications',
                subtitle: 'Standard list · shadow kicks in on scroll',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PreviewMyApplications()),
                ),
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
