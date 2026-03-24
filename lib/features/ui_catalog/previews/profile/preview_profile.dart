import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_digital_id.dart';
import 'preview_edit_profile.dart';
import 'preview_participation_summary.dart';
import 'preview_settings.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────
const _kName = 'Ahmad Faiz bin Abdullah';
const _kStudentId = '22WMR08765';
const _kFaculty = 'Faculty of Computing & Information Technology';

// ─────────────────────────────────────────────────────────────────────────────

class PreviewProfile extends StatelessWidget {
  const PreviewProfile({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'PROFILE',
          style: TextStyle(letterSpacing: 2.5, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // ── Profile Header ────────────────────────────────────────────
          const _ProfileHeader(),
          const SizedBox(height: 28),

          // ── Menu Items ────────────────────────────────────────────────
          _MenuItem(
            icon: Icons.emoji_events_outlined,
            iconColor: AppColors.award,
            label: 'Portfolio',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PreviewParticipationSummary(),
              ),
            ),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.groups_outlined,
            label: 'Clubs',
            onTap: () {},
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.calendar_today_outlined,
            label: 'Events',
            onTap: () {},
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.assignment_outlined,
            label: 'Applications',
            onTap: () {},
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.qr_code_2_outlined,
            label: 'QR code',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PreviewDigitalId()),
            ),
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.calendar_month_outlined,
            label: 'My Timetable',
            onTap: () {},
          ),
          const _Divider(),
          _MenuItem(
            icon: Icons.settings_outlined,
            label: 'Settings',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PreviewSettings()),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Profile Header — avatar + info + university badge
// ═══════════════════════════════════════════════════════════════════════

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = '$_kFaculty | $_kStudentId';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Avatar with edit badge ──────────────────────────────────
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.brandLight,
                child: Text(
                  _kName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppColors.white,
                  ),
                ),
              ),
              // Edit badge
              Positioned(
                bottom: 0,
                right: -2,
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PreviewEditProfile(),
                    ),
                  ),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.edit,
                      size: 13,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),

          // ── Text info ───────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'realname',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '@ ahmad_faiz',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),

          // ── University badge ────────────────────────────────────────
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.brandLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              size: 22,
              color: AppColors.brand,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Menu Item
// ═══════════════════════════════════════════════════════════════════════

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: iconColor ?? theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Text(label, style: theme.textTheme.bodyLarge),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: theme.colorScheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      indent: 24,
      endIndent: 24,
      color: AppColors.grey,
    );
  }
}
