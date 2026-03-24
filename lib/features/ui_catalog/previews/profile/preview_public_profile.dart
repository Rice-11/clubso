import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Design tokens ──────────────────────────────────────────────────────────
const double _hPad = 20.0;

// ── Mock data ─────────────────────────────────────────────────────────────────

const _kName = 'Ahmad Faiz bin Abdullah';
const _kStudentId = '22WMR08765';
const _kProgram = 'Bachelor of Computer Science';
const _kYear = 'Year 3';
const _kBio =
    'Passionate about technology and innovation. Active in CS Society and Drama Club.';
const _kFaculty = 'Faculty of Computing & IT';
const _kUniversity = 'TAR UMT';

const _kInterests = [
  'Technology',
  'Programming',
  'Photography',
  'Volunteering',
];

const _kSkillTags = [
  'Leadership',
  'Programming',
  'Event Planning',
  'Public Speaking',
];

class _MockClub {
  const _MockClub({required this.initial, required this.name, required this.role});
  final String initial;
  final String name;
  final String role;
}

class _MockEvent {
  const _MockEvent({required this.title, required this.date, required this.isVolunteer});
  final String title;
  final String date;
  final bool isVolunteer;
}

const _kClubs = [
  _MockClub(initial: 'C', name: 'CS Society', role: 'committee'),
  _MockClub(initial: 'D', name: 'Drama Club', role: 'member'),
];

const _kEvents = [
  _MockEvent(
    title: 'Annual Hackathon 2025',
    date: '15 Mar 2025',
    isVolunteer: false,
  ),
  _MockEvent(
    title: 'Welcome Week Volunteer',
    date: '1 Mar 2025',
    isVolunteer: true,
  ),
  _MockEvent(
    title: 'Drama Club Showcase',
    date: '10 Feb 2025',
    isVolunteer: false,
  ),
];

const _kBadges = ['First Steps', 'Event Pro', 'Team Player'];

// ─────────────────────────────────────────────────────────────────────────────

class PreviewPublicProfile extends StatelessWidget {
  const PreviewPublicProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: theme.colorScheme.onSurface,
        title: Text(
          _kName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Identity block
            const _IdentityBlock(),

            // Interests strip
            const _InterestsStrip(),

            // Info table
            const _InfoTable(),

            // Active clubs
            const _ClubsSection(),

            // Events attended
            const _EventsSection(),

            // Showcase badges
            const _BadgesSection(),

            // Skills
            const _SkillsSection(),

            // Portfolio link
            const _PortfolioSection(url: 'https://linkedin.com/in/ahmadfahiz'),

            const SizedBox(height: 56),
          ],
        ),
      ),
    );
  }
}

// ─── Identity block ────────────────────────────────────────────────────────

class _IdentityBlock extends StatelessWidget {
  const _IdentityBlock();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const subtitle = '$_kFaculty | $_kStudentId';

    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, 8, _hPad, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar circle
              CircleAvatar(
                radius: 36,
                backgroundColor: const Color(0xFFDADAD4),
                child: Text(
                  _kName[0].toUpperCase(),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w500,
                    color: Colors.black.withValues(alpha: 0.38),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '@ ahmad_faiz',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.4,
                        height: 1.1,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _kBio,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                        height: 1.45,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Interests strip ───────────────────────────────────────────────────────

class _InterestsStrip extends StatelessWidget {
  const _InterestsStrip();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < _kInterests.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '•',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.greyDark),
                    ),
                  ),
                Text(
                  _kInterests[i],
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Info table ────────────────────────────────────────────────────────────

class _InfoTable extends StatelessWidget {
  const _InfoTable();

  @override
  Widget build(BuildContext context) {
    const rows = [
      (label: 'Faculty', value: _kFaculty),
      (label: 'Programme', value: _kProgram),
      (label: 'Year of Study', value: _kYear),
      (label: 'Semester', value: 'Semester 1'),
      (label: 'University', value: _kUniversity),
      (label: 'Member Since', value: 'March 2023'),
    ];

    return Column(
      children: [
        _Hairline(),
        for (int i = 0; i < rows.length; i++) ...[
          _LabelValueRow(label: rows[i].label, value: rows[i].value),
          _Hairline(),
        ],
      ],
    );
  }
}

class _LabelValueRow extends StatelessWidget {
  const _LabelValueRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              height: 1.3,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
                height: 1.3,
              ),
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section title ─────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, 36, _hPad, 16),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
    );
  }
}

// ─── Active clubs ──────────────────────────────────────────────────────────

class _ClubsSection extends StatelessWidget {
  const _ClubsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(text: 'Active Clubs'),
        _Hairline(),
        for (int i = 0; i < _kClubs.length; i++) ...[
          _ClubRow(club: _kClubs[i]),
          if (i < _kClubs.length - 1) _Hairline(indent: _hPad + 36 + 12),
        ],
        _Hairline(),
      ],
    );
  }
}

class _ClubRow extends StatelessWidget {
  const _ClubRow({required this.club});

  final _MockClub club;

  String get _roleLabel => switch (club.role) {
        'president' => 'President',
        'vice_president' => 'VP',
        'secretary' => 'Secretary',
        'treasurer' => 'Treasurer',
        'committee' => 'Committee',
        _ => 'Member',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 13),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.brandLight,
            child: Text(
              club.initial,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.brandDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              club.name,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _roleLabel,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: AppColors.greyDark),
          ),
        ],
      ),
    );
  }
}

// ─── Events attended ───────────────────────────────────────────────────────

class _EventsSection extends StatelessWidget {
  const _EventsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(text: 'Events Attended'),
        _Hairline(),
        for (int i = 0; i < _kEvents.length; i++) ...[
          _EventRow(event: _kEvents[i]),
          if (i < _kEvents.length - 1) _Hairline(indent: _hPad + 36 + 12),
        ],
        _Hairline(),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final _MockEvent event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVol = event.isVolunteer;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (isVol ? AppColors.success : AppColors.brand)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isVol
                  ? Icons.volunteer_activism_outlined
                  : Icons.event_outlined,
              size: 17,
              color: isVol ? AppColors.success : AppColors.brand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  event.date,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.greyDark),
                ),
              ],
            ),
          ),
          if (isVol) ...[
            const SizedBox(width: 8),
            Text(
              'Volunteer',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.success,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Showcase badges ───────────────────────────────────────────────────────

class _BadgesSection extends StatelessWidget {
  const _BadgesSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(text: 'Showcase Badges'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _hPad),
          child: Row(
            children: _kBadges.take(3).map((name) {
              return Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.award.withValues(alpha: 0.1),
                        border: Border.all(
                          color: AppColors.award.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        color: AppColors.award,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: 60,
                      child: Text(
                        name,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: AppColors.greyDark),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ─── Skills section ────────────────────────────────────────────────────────

class _SkillsSection extends StatelessWidget {
  const _SkillsSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(text: 'Skills'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _hPad),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kSkillTags.map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.info.withValues(alpha: 0.35),
                  ),
                  borderRadius: BorderRadius.circular(20),
                  color: AppColors.info.withValues(alpha: 0.06),
                ),
                child: Text(
                  tag,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.info,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

// ─── Portfolio section ─────────────────────────────────────────────────────

class _PortfolioSection extends StatelessWidget {
  const _PortfolioSection({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, 24, _hPad, 0),
      child: Row(
        children: [
          const Icon(Icons.link_rounded, size: 16, color: AppColors.info),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              url,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.info,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.info,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared primitives ─────────────────────────────────────────────────────

class _Hairline extends StatelessWidget {
  const _Hairline({this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE8E8E8);
    return Divider(height: 1, thickness: 0.5, indent: indent, color: color);
  }
}
