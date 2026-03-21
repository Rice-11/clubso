/// Static preview of [LeaderApplicationsScreen] — list + tappable detail sheet.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewLeaderApplications extends StatelessWidget {
  const PreviewLeaderApplications({super.key});

  static const _apps = [
    (
      initial: 'A',
      name: 'Ahmad Razif',
      programme: 'Bachelor of CS · Year 3',
      daysLeft: 8,
      reason:
          'I want to help organise technical workshops and bring value to the club through my development skills.',
      commitment: 'Moderate',
      role: 'Committee',
      skillCount: 3,
      hasPortfolio: true,
    ),
    (
      initial: 'S',
      name: 'Sarah Lim',
      programme: 'Bachelor of IT · Year 2',
      daysLeft: 2,
      reason:
          'Photography has always been my passion and I believe I can contribute to the club\'s visual content.',
      commitment: 'Casual',
      role: 'Member',
      skillCount: 2,
      hasPortfolio: false,
    ),
    (
      initial: 'R',
      name: 'Raj Kumar',
      programme: 'Diploma SE · Year 1',
      daysLeft: 5,
      reason:
          'Looking to develop my public speaking and debate skills under mentorship.',
      commitment: 'Dedicated',
      role: 'Vice President',
      skillCount: 3,
      hasPortfolio: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Applications (3)'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.grey, height: 1),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 20),
        itemCount: _apps.length,
        itemBuilder: (context, index) {
          final app = _apps[index];
          return _MockAppCard(app: app);
        },
      ),
    );
  }
}

class _MockAppCard extends StatelessWidget {
  const _MockAppCard({required this.app});

  final ({
    String initial,
    String name,
    String programme,
    int daysLeft,
    String reason,
    String commitment,
    String role,
    int skillCount,
    bool hasPortfolio,
  }) app;

  @override
  Widget build(BuildContext context) {
    final urgentExpiry = app.daysLeft <= 2;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: AppColors.white,
      child: InkWell(
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _MockDetailSheet(app: app),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.brandLight,
                    child: Text(
                      app.initial,
                      style: TextStyle(
                          color: AppColors.brand,
                          fontWeight: FontWeight.w700,
                          fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text(app.programme,
                            style: TextStyle(
                                color: AppColors.greyDark, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: urgentExpiry
                          ? AppColors.warning.withValues(alpha: 0.1)
                          : AppColors.grey.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${app.daysLeft} days left',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: urgentExpiry ? AppColors.warning : AppColors.greyDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded,
                      color: AppColors.grey, size: 20),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                app.reason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    color: AppColors.black.withValues(alpha: 0.6),
                    height: 1.4),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _MiniChip(Icons.coffee_rounded, app.commitment, AppColors.brand),
                  _MiniChip(Icons.flag_outlined, app.role, AppColors.info),
                  _MiniChip(
                      Icons.label_outline, '${app.skillCount} skills', AppColors.greyDark),
                  if (app.hasPortfolio)
                    _MiniChip(Icons.link_rounded, 'Portfolio', AppColors.greyDark),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip(this.icon, this.label, this.color);

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(label,
              style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _MockDetailSheet extends StatelessWidget {
  const _MockDetailSheet({required this.app});

  final ({
    String initial,
    String name,
    String programme,
    int daysLeft,
    String reason,
    String commitment,
    String role,
    int skillCount,
    bool hasPortfolio,
  }) app;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(blurRadius: 24, color: Color(0x1F000000), offset: Offset(0, -4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 20),
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenH * 0.80),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 152),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Applicant header
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.brandLight,
                        child: Text(app.initial,
                            style: TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.w700,
                                fontSize: 20)),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(app.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(app.programme,
                              style: TextStyle(
                                  color: AppColors.greyDark, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Academic card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.grey),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _StatItem('University', 'TAR UMT'),
                        _StatItem('Intake', 'March 2023'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 14),
                  // Fact chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FactChip(
                          Icons.coffee_rounded,
                          '${app.commitment} · 3–5 hrs/wk',
                          AppColors.brand),
                      _FactChip(Icons.flag, '${app.role} Member', AppColors.info),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 14),
                  // Motivation
                  Row(
                    children: [
                      Icon(Icons.format_quote_rounded,
                          size: 18, color: AppColors.greyDark),
                      const SizedBox(width: 6),
                      Text('Motivation',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.brand.withValues(alpha: 0.05),
                      border: Border.all(
                          color: AppColors.brand.withValues(alpha: 0.15)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      app.reason,
                      style: const TextStyle(fontSize: 14, height: 1.55),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Skills & Interests
                  Row(
                    children: [
                      Icon(Icons.interests_rounded,
                          size: 18, color: AppColors.greyDark),
                      const SizedBox(width: 6),
                      Text('Skills & Interests',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Skills',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ['Flutter', 'React', 'Node.js'].map((s) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.brand.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(s,
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.brand,
                                fontWeight: FontWeight.w500)),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Text('Interests',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ['Technology', 'Gaming', 'Open Source'].map((s) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(s,
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.success,
                                fontWeight: FontWeight.w500)),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          // Sticky footer
          Container(
            height: 100,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.white,
              border: Border(top: BorderSide(color: AppColors.grey)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: BorderSide(color: AppColors.danger),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Reject',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: AppColors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Approve',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 11, color: AppColors.greyDark)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _FactChip extends StatelessWidget {
  const _FactChip(this.icon, this.label, this.color);
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
