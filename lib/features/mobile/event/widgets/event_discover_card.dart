library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/event_model.dart';

// ── Layout constants ──────────────────────────────────────────────────────────
const _kImageHeight = 190.0;
const _kLogoSize = 52.0;
const _kImagePadding = 8.0; // white bezel around the photo

/// How many px of the logo sit INSIDE the image area.
const _kLogoOverlapAbove = _kLogoSize * 0.25; // 25% in, 75% out

/// Event discovery card.
///
/// • With image  — photo fills the top, logo badge overlaps the image/panel
///                 boundary (identical pattern to the club detail hero section).
/// • No image    — clean white card, logo badge sits inside the info row.
class EventDiscoverCard extends StatelessWidget {
  const EventDiscoverCard({super.key, required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVolunteer = event.eventType == EventType.volunteer;

    return GestureDetector(
      onTap: () => context.pushNamed(
        RouteNames.eventDetail,
        pathParameters: {'id': event.id},
      ),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: event.imageUrl != null
            ? _CardWithImage(event: event, isVolunteer: isVolunteer)
            : _CardNoImage(event: event, isVolunteer: isVolunteer),
      ),
    );
  }
}

// ── Card variant: has event photo ─────────────────────────────────────────────

class _CardWithImage extends StatelessWidget {
  const _CardWithImage({required this.event, required this.isVolunteer});

  final EventModel event;
  final bool isVolunteer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Event photo ─────────────────────────────────────────────
            // 8 px padding on left / right / top creates the white bezel.
            // Inner radius = outer(16) − inset(8) = 8 px for a smooth
            // nested-corner look. The outer card's Clip.hardEdge handles
            // the overall 16 px card corners.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                _kImagePadding, _kImagePadding, _kImagePadding, 0,
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                  bottomLeft: Radius.circular(5),
                  bottomRight: Radius.circular(5),
                ),
                child: SizedBox(
                  height: _kImageHeight,
                  child: CachedNetworkImage(
                    imageUrl: event.imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        const ColoredBox(color: AppColors.brandLight),
                    errorWidget: (_, __, ___) =>
                        const ColoredBox(color: AppColors.brandLight),
                  ),
                ),
              ),
            ),

            // ── Info section (sits on the same white card background) ───
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title row — spacer reserves logo's horizontal footprint
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(width: _kLogoSize + 14),
                      Expanded(
                        child: Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _TypeChip(isVolunteer: isVolunteer, event: event),
                    ],
                  ),

                  const SizedBox(height: 14),

                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: _fmtDate(event.startTime),
                    trailing: _fmtTime(event.startTime),
                  ),
                  const _DashedConnector(),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: event.isOnline
                        ? 'Online'
                        : (event.venueName ?? 'Venue TBC'),
                    trailing: _fmtTime(event.endTime),
                  ),
                ],
              ),
            ),
          ],
        ),

        // ── Logo badge overlapping image / panel boundary ───────────────
        // 40% of logo sits in the image, 60% hangs into the white panel.
        // Mirrors: Positioned(top: _kBannerHeight - _kAvatarRadius * 0.4)
        // in club_detail_screen.dart's _HeroSection.
        Positioned(
          top: _kImagePadding + _kImageHeight - _kLogoOverlapAbove,
          left: 16,
          child: _ClubLogoBadge(
            logoUrl: event.clubLogoUrl,
            clubName: event.clubName,
          ),
        ),
      ],
    );
  }
}

// ── Card variant: no event photo ──────────────────────────────────────────────

class _CardNoImage extends StatelessWidget {
  const _CardNoImage({required this.event, required this.isVolunteer});

  final EventModel event;
  final bool isVolunteer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ClubLogoBadge(
                logoUrl: event.clubLogoUrl,
                clubName: event.clubName,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _TypeChip(isVolunteer: isVolunteer, event: event),
            ],
          ),

          const SizedBox(height: 14),

          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: _fmtDate(event.startTime),
            trailing: _fmtTime(event.startTime),
          ),
          const _DashedConnector(),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: event.isOnline ? 'Online' : (event.venueName ?? 'Venue TBC'),
            trailing: _fmtTime(event.endTime),
          ),
        ],
      ),
    );
  }
}

String _fmtDate(DateTime dt) => DateFormat('EEE, d MMM').format(dt.toLocal());
String _fmtTime(DateTime dt) => DateFormat('h:mm a').format(dt.toLocal());

// ── Club Logo Badge ────────────────────────────────────────────────────────────

class _ClubLogoBadge extends StatelessWidget {
  const _ClubLogoBadge({this.logoUrl, this.clubName});

  final String? logoUrl;
  final String? clubName;

  String _initials(String name) {
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _kLogoSize,
      height: _kLogoSize,
      decoration: BoxDecoration(
        color: AppColors.brandLight,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: logoUrl != null
            ? CachedNetworkImage(
                imageUrl: logoUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => _fallback(),
                errorWidget: (_, __, ___) => _fallback(),
              )
            : _fallback(),
      ),
    );
  }

  Widget _fallback() {
    final initials = clubName != null ? _initials(clubName!) : '?';
    return Container(
      color: AppColors.brandDark,
      alignment: Alignment.center,
      child: Text(
        initials,
        style: const TextStyle(
          fontFamily: 'PretendardVariable',
          fontVariations: [FontVariation('wght', 700)],
          fontSize: 16,
          color: AppColors.white,
        ),
      ),
    );
  }
}

// ── Type Chip ──────────────────────────────────────────────────────────────────

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.isVolunteer, required this.event});

  final bool isVolunteer;
  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;

    if (isVolunteer) {
      label = 'Volunteer';
      color = AppColors.info;
    } else if (event.isFull) {
      label = 'Full';
      color = AppColors.danger;
    } else {
      final spots = event.availableSpots;
      label = spots > 0 ? '$spots spots' : 'Open';
      color = AppColors.success;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(50),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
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

// ── Info Row ───────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.trailing,
  });

  final IconData icon;
  final String label;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.greyDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          trailing,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}

// ── Dashed Vertical Connector ──────────────────────────────────────────────────

class _DashedConnector extends StatelessWidget {
  const _DashedConnector();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, top: 5, bottom: 5),
      child: CustomPaint(
        size: const Size(2, 10),
        painter: _DashPainter(),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.greyDark.withValues(alpha: 0.45)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    const dashLen = 2.5;
    const gapLen = 2.0;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, (y + dashLen).clamp(0, size.height)),
        paint,
      );
      y += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}
