/// Preview: Event Detail — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

const _kEventName = 'Annual Hackathon 2025';
const _kEventDate = 'Sat, 15 Mar 2025 · 9:00 AM';
const _kEventVenue = 'MPH Block A, Level 2';
const _kEventCapacity = 80;
const _kClubName = 'Computer Science Society';

class PreviewEventDetail extends StatelessWidget {
  const PreviewEventDetail({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
              shape: const StadiumBorder(),
              minimumSize: const Size.fromHeight(50),
            ),
            child: const Text(
              'Register',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.people_outlined), onPressed: () {}),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                _kEventName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(shadows: [Shadow(blurRadius: 4)]),
              ),
              background: Container(color: AppColors.brandDark),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status badges
                  Wrap(
                    spacing: 6,
                    children: [
                      _Badge(label: 'Published', color: AppColors.success),
                      _Badge(label: 'Event', color: AppColors.info, outlined: true),
                    ],
                  ),
                  const SizedBox(height: 12),

                  _InfoRow(icon: Icons.access_time, text: '$_kEventDate – 6:00 PM'),
                  const SizedBox(height: 6),
                  const _InfoRow(icon: Icons.location_on_outlined, text: _kEventVenue),
                  const SizedBox(height: 6),
                  const _InfoRow(
                    icon: Icons.event_available,
                    text: 'Registration closes: Fri, 14 Mar 2025 · 11:59 PM',
                  ),
                  const SizedBox(height: 16),

                  // Stats
                  Row(
                    children: [
                      _StatBox(label: 'Registered', value: '54/$_kEventCapacity'),
                      const SizedBox(width: 12),
                      _StatBox(
                        label: 'Available',
                        value: '26',
                        valueColor: AppColors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // About
                  Text(
                    'About',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Join us for the Annual Hackathon 2025! Compete in teams of 2–4 '
                    'and build innovative solutions. This year\'s theme is "AI for '
                    'Social Good". Open to all university students. Meals and '
                    'refreshments provided.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),

                  // Organiser
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.brandLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.groups, color: AppColors.brand, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Organiser',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: AppColors.greyDark),
                            ),
                            Text(
                              _kClubName,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Moments row
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.brandLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.photo_library_outlined,
                        color: AppColors.brand,
                        size: 20,
                      ),
                    ),
                    title: const Text('Event Moments'),
                    subtitle: const Text('12 photos shared by attendees'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────
// Shared helpers (private to this file)
// ─────────────────────────────────────────

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color, this.outlined = false});

  final String label;
  final Color color;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: outlined ? Colors.transparent : color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: outlined ? Border.all(color: color.withValues(alpha: 0.5)) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.greyDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.greyDark),
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}
