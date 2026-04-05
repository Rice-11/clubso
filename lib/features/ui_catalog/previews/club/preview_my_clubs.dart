/// Preview: My Clubs — static replica.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import 'preview_club_detail.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

typedef _MembershipData = ({
  String clubId,
  String clubName,
  String clubCategory,
  String role,
  bool isLeadership,
  String joinedSince,
});

const _kMockMemberships = <_MembershipData>[
  (
    clubId: 'cs-001',
    clubName: 'Computer Science Society',
    clubCategory: 'Academic',
    role: 'President',
    isLeadership: true,
    joinedSince: 'Mar 2023',
  ),
  (
    clubId: 'photo-001',
    clubName: 'Photography Club',
    clubCategory: 'Arts',
    role: 'Committee Member',
    isLeadership: false,
    joinedSince: 'Sep 2023',
  ),
  (
    clubId: 'debate-001',
    clubName: 'Debate Society',
    clubCategory: 'Cultural',
    role: 'Member',
    isLeadership: false,
    joinedSince: 'Jan 2024',
  ),
];

class PreviewMyClubs extends StatelessWidget {
  const PreviewMyClubs({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Clubs'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'My Clubs',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          for (final m in _kMockMemberships) _MembershipCard(membership: m),
        ],
      ),
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.membership});

  final _MembershipData membership;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PreviewClubDetail()),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
            // Club logo placeholder
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.brandLight,
              child: Text(
                membership.clubName[0],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Text info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    membership.clubName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    membership.clubCategory,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _RoleBadge(
                        role: membership.role,
                        isLeadership: membership.isLeadership,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Since ${membership.joinedSince}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.grey),
          ],
          ),
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role, required this.isLeadership});

  final String role;
  final bool isLeadership;

  Color _color(String role) {
    if (isLeadership) return AppColors.award;
    if (role == 'Secretary' || role == 'Treasurer') return AppColors.brand;
    if (role == 'Committee Member' || role == 'Committee') return AppColors.info;
    return AppColors.greyDark;
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(role);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        role,
        style: TextStyle(
          fontFamily: 'PretendardVariable',
          fontVariations: const [FontVariation('wght', 600)],
          fontSize: 11,
          color: color,
        ),
      ),
    );
  }
}
