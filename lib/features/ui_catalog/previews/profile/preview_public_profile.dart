/// Static preview of [PublicProfileScreen].
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewPublicProfile extends StatelessWidget {
  const PreviewPublicProfile({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Sarah Lim'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: const [
            _IdentityBlock(),
            _InterestsStrip(),
            _InfoTable(),
            _ClubsSection(),
            _EventsSection(),
            SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _IdentityBlock extends StatelessWidget {
  const _IdentityBlock();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.brand,
            child: Text('SL',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white)),
          ),
          const SizedBox(height: 14),
          Text('Sarah Lim',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  )),
          const SizedBox(height: 4),
          const Text('@sarahlim',
              style: TextStyle(color: AppColors.greyDark, fontSize: 13)),
          const SizedBox(height: 8),
          const Text(
            'UI/UX enthusiast · Photography lover · Tech curious',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.greyDark, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _InterestsStrip extends StatelessWidget {
  const _InterestsStrip();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SizedBox(
        height: 32,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: ['UI/UX', 'Photography', 'Technology', 'Reading', 'Travel']
              .map((tag) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.brandLight.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(tag,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandDark)),
                    ),
                  ))
              .toList(),
        ),
      ),
    );
  }
}

class _InfoTable extends StatelessWidget {
  const _InfoTable();

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('University', 'TAR UMT'),
      ('Faculty', 'Faculty of Computing & IT'),
      ('Programme', 'Bachelor of Information Technology'),
      ('Year', 'Year 2'),
    ];

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.grey),
          bottom: BorderSide(color: AppColors.grey),
        ),
      ),
      child: Column(
        children: rows.asMap().entries.map((entry) {
          final isLast = entry.key == rows.length - 1;
          final (label, value) = entry.value;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : Border(bottom: BorderSide(color: AppColors.grey)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 110,
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.greyDark)),
                ),
                Expanded(
                  child: Text(value,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ClubsSection extends StatelessWidget {
  const _ClubsSection();

  @override
  Widget build(BuildContext context) {
    final clubs = [
      ('T', 'Tech Society', 'Member'),
      ('P', 'Photography Club', 'Committee'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Text('Active Clubs',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
        ...clubs.map((c) {
          final (initial, name, role) = c;
          final chipColor = role == 'Committee' ? AppColors.warning : AppColors.greyDark;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.brandLight,
                  child: Text(initial,
                      style: TextStyle(
                          color: AppColors.brand,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: chipColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(role,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: chipColor)),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _EventsSection extends StatelessWidget {
  const _EventsSection();

  @override
  Widget build(BuildContext context) {
    final events = [
      ('15', 'MAR', 'Annual Hackathon', 'Tech Society'),
      ('10', 'MAR', 'UI/UX Workshop', 'Tech Society'),
      ('08', 'MAR', 'Photography Walk', 'Photography Club'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Text('Events Attended',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text('12 events',
              style: TextStyle(fontSize: 12, color: AppColors.greyDark)),
        ),
        ...events.map((e) {
          final (day, month, title, club) = e;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.brand.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(day,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brand,
                              height: 1)),
                      Text(month,
                          style: TextStyle(
                              fontSize: 9,
                              color: AppColors.brand,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(club,
                          style: TextStyle(
                              fontSize: 12, color: AppColors.greyDark)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
