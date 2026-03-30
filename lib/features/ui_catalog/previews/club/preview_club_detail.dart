/// Preview: Club Detail — static replica.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_club_apply.dart';
import 'preview_club_events.dart';
import 'preview_club_members.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────
const _kClubName = 'Computer Science Society';
const _kClubCategory = 'Academic';
const _kClubDesc =
    'A student-led society for CS enthusiasts. We host hackathons, workshops, and networking events throughout the year.';
const _kMemberCount = 248;
const _kPageBg = Color(0xFFF5F5F7);
const _kBannerHeight = 240.0;
const _kAvatarRadius = 40.0;
const _kDesignHeight = 380.0;

class PreviewClubDetail extends StatefulWidget {
  const PreviewClubDetail({super.key});

  @override
  State<PreviewClubDetail> createState() => _PreviewClubDetailState();
}

class _PreviewClubDetailState extends State<PreviewClubDetail> {
  final _scrollCtrl = ScrollController();
  double _barOpacity = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_updateBarOpacity);
  }

  @override
  void dispose() {
    _scrollCtrl
      ..removeListener(_updateBarOpacity)
      ..dispose();
    super.dispose();
  }

  void _updateBarOpacity() {
    if (!_scrollCtrl.hasClients) return;
    const collapseRange = 200.0;
    final t = (_scrollCtrl.offset / collapseRange).clamp(0.0, 1.0);
    if ((t - _barOpacity).abs() > 0.015) setState(() => _barOpacity = t);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expandedHeight = _kDesignHeight - MediaQuery.paddingOf(context).top;
    final barBg = Color.lerp(Colors.transparent, _kPageBg, _barOpacity)!;
    final barFg = Color.lerp(Colors.white, AppColors.black, _barOpacity)!;

    return Scaffold(
      backgroundColor: _kPageBg,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PreviewClubApply()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Apply to Join'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
              minimumSize: const Size(double.infinity, 52),
              shape: const StadiumBorder(),
              textStyle: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
      body: DefaultTabController(
        length: 2,
        child: NestedScrollView(
          controller: _scrollCtrl,
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              backgroundColor: barBg,
              foregroundColor: barFg,
              surfaceTintColor: Colors.transparent,
              expandedHeight: expandedHeight,
              pinned: true,
              forceElevated: innerBoxIsScrolled,
              centerTitle: true,
              title: Text(
                _kClubName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: barFg,
                ),
              ),
              actions: [
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.share_outlined, size: 20),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.none,
                background: _HeroSection(),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(56),
                child: Container(
                  color: _kPageBg,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.brand, width: 1.5),
                      ),
                      child: TabBar(
                        indicator: const BoxDecoration(color: AppColors.brand),
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicatorPadding: EdgeInsets.zero,
                        dividerColor: Colors.transparent,
                        splashBorderRadius: BorderRadius.circular(22),
                        labelColor: Colors.white,
                        unselectedLabelColor: AppColors.black,
                        labelStyle: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        tabs: const [
                          Tab(text: 'Details'),
                          Tab(text: 'Posts'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              // ── Tab 0: Details ─────────────────────────────────────────
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  // Club Details stats card
                  _SectionCard(
                    title: 'Club Details',
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Row(
                        children: [
                          const Expanded(
                            child: _StatItem(
                              label: 'Members',
                              value: '$_kMemberCount',
                              icon: Icons.people_outline,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: AppColors.grey,
                          ),
                          const Expanded(
                            child: _StatItem(
                              label: 'Events',
                              value: '12',
                              icon: Icons.event_outlined,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: AppColors.grey,
                          ),
                          const Expanded(
                            child: _StatItem(
                              label: 'Since',
                              value: '2019',
                              icon: Icons.calendar_today_outlined,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // About card
                  _SectionCard(
                    title: 'About',
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _kClubDesc,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyDark,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Membership section
                  _SectionCard(
                    title: 'Membership',
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.brand.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.badge_outlined,
                                color: AppColors.brandDark,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Member',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.brandDark,
                                      ),
                                ),
                                Text(
                                  'Since Jan 2024',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.greyDark),
                                ),
                              ],
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                              color: AppColors.brandDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _QuickLinkTile(
                                icon: Icons.people_outlined,
                                label: 'Members',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PreviewClubMembers(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QuickLinkTile(
                                icon: Icons.event_outlined,
                                label: 'Events',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PreviewClubEvents(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: _QuickLinkTile(
                                icon: Icons.folder_outlined,
                                label: 'Documents',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            onPressed: () {},
                            icon: const Icon(Icons.exit_to_app, size: 18),
                            label: const Text('Leave Club'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              textStyle: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // ── Tab 1: Posts ────────────────────────────────────────────
              ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  _MockPostCard(
                    authorName: 'Ahmad Faiz',
                    timeAgo: '2 hours ago',
                    content:
                        'Excited to announce our upcoming Hackathon 2024! Register now to secure your spot. Limited seats available.',
                    likesCount: 24,
                    commentsCount: 8,
                  ),
                  _MockPostCard(
                    authorName: 'Sarah Lim',
                    timeAgo: '1 day ago',
                    content:
                        'Great turnout for last week\'s workshop on Machine Learning! Thanks to everyone who attended.',
                    likesCount: 47,
                    commentsCount: 12,
                  ),
                  _MockPostCard(
                    authorName: 'CS Society',
                    timeAgo: '3 days ago',
                    content:
                        'New semester, new opportunities! Check out our event schedule for the upcoming months.',
                    likesCount: 35,
                    commentsCount: 5,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Hero section ──────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        // Page background
        Positioned.fill(child: Container(color: _kPageBg)),

        // Banner gradient placeholder
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _kBannerHeight,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5E8E73), AppColors.brandDark],
              ),
            ),
          ),
        ),

        // Dark scrim at top
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 110,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.68),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Avatar
        Positioned(
          top: _kBannerHeight - _kAvatarRadius * 0.4,
          left: 16,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _kPageBg, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const CircleAvatar(
              radius: _kAvatarRadius,
              backgroundColor: AppColors.brandLight,
              child: Text(
                'C',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brand,
                ),
              ),
            ),
          ),
        ),

        // Club name + category
        Positioned(
          top: _kBannerHeight + 8,
          left: 16 + _kAvatarRadius * 2 + 14,
          right: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _kClubName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    _kClubCategory,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const _StatusTag(label: 'Active', color: AppColors.success),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Section card ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.grey),
      ),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

// ── Stat item ─────────────────────────────────────────────────────────────────

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.greyDark),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.black,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}

// ── Quick link tile ───────────────────────────────────────────────────────────

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.brandDark),
            const SizedBox(height: 5),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── Mock post card ────────────────────────────────────────────────────────────

class _MockPostCard extends StatelessWidget {
  const _MockPostCard({
    required this.authorName,
    required this.timeAgo,
    required this.content,
    required this.likesCount,
    required this.commentsCount,
  });

  final String authorName;
  final String timeAgo;
  final String content;
  final int likesCount;
  final int commentsCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.brandLight,
                  child: Text(
                    authorName[0],
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        authorName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        timeAgo,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.favorite_border,
                  size: 16,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  '$likesCount',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                const SizedBox(width: 16),
                const Icon(
                  Icons.chat_bubble_outline,
                  size: 16,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  '$commentsCount',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
