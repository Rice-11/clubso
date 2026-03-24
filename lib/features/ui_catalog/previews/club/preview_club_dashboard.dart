/// Preview: Club Dashboard (Leader view) — static replica.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_club_members.dart';
import 'preview_leader_applications.dart';
import 'preview_club_documents.dart';
import 'preview_leadership_transfer.dart';
import 'preview_club_events.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────
const _kMemberCount = 248;
const _kHealthScore = 78;

class PreviewClubDashboard extends StatelessWidget {
  const PreviewClubDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Club Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _HealthCard(score: _kHealthScore),
          const SizedBox(height: 16),
          Text(
            'Management',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _DashboardTile(
            icon: Icons.people_outlined,
            title: 'Members',
            subtitle: '$_kMemberCount active members',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PreviewClubMembers()),
            ),
          ),
          _DashboardTile(
            icon: Icons.assignment_outlined,
            title: 'Applications',
            subtitle: 'Review pending applications',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PreviewLeaderApplications(),
              ),
            ),
          ),
          _DashboardTile(
            icon: Icons.folder_outlined,
            title: 'Documents',
            subtitle: 'Club constitution and reports',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PreviewClubDocuments()),
            ),
          ),
          _DashboardTile(
            icon: Icons.comment_outlined,
            title: 'Comment Moderation',
            subtitle: 'Review reported comments',
            onTap: () {},
          ),
          const SizedBox(height: 16),
          Text(
            'Events',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _DashboardTile(
            icon: Icons.event_note_outlined,
            title: 'Event Management',
            subtitle: 'Manage and create club events',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PreviewClubEvents()),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Leadership',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _DashboardTile(
            icon: Icons.swap_horiz,
            title: 'Transfer Leadership',
            subtitle: 'Transfer president role to another member',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PreviewLeadershipTransfer(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final color = score >= 70
        ? AppColors.success
        : score >= 40
            ? AppColors.warning
            : AppColors.danger;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 6,
                  backgroundColor: color.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
                Text(
                  '$score',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Club Health Score',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  score >= 70
                      ? 'Excellent — Keep it up!'
                      : score >= 40
                          ? 'Moderate — Host more events'
                          : 'Low — Needs attention',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.brandDark, size: 20),
        ),
        title: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: AppColors.greyDark),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.grey),
        onTap: onTap,
      ),
    );
  }
}
