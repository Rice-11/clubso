import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import 'ds_helpers.dart';

// ── Shared font constant ───────────────────────────────────────────────────────

const _kFont = AppTypography.fontFamily;

// ─────────────────────────────────────────────────────────────────────────────
// Status
// ─────────────────────────────────────────────────────────────────────────────

enum _Status { online, away, offline }

Color _statusColor(_Status s) => switch (s) {
      _Status.online => AppColors.success,
      _Status.away => AppColors.warning,
      _Status.offline => AppColors.grey,
    };

String _statusLabel(_Status s) => switch (s) {
      _Status.online => 'Online',
      _Status.away => 'Away',
      _Status.offline => 'Offline',
    };

// ─────────────────────────────────────────────────────────────────────────────
// Letter avatar helper
// ─────────────────────────────────────────────────────────────────────────────

Widget _letter(String initials, double radius) => CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brandLight,
      child: Text(
        initials,
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: radius * 0.5,
          fontWeight: FontWeight.w700,
          color: AppColors.brandDark,
        ),
      ),
    );

// ─────────────────────────────────────────────────────────────────────────────
// Generated-color palette — deterministic from first initial, Vercel-style
// ─────────────────────────────────────────────────────────────────────────────

// 8 pastel pairs. Same initial → same color always.
const _kPalette = [
  (bg: Color(0xFFFFF3EC), fg: Color(0xFFC87840)), // peach
  (bg: Color(0xFFEAF0FF), fg: Color(0xFF4E78C8)), // periwinkle
  (bg: Color(0xFFE2FAF0), fg: Color(0xFF2A9460)), // mint
  (bg: Color(0xFFFEEEF6), fg: Color(0xFFC84888)), // rose
  (bg: Color(0xFFF0ECFF), fg: Color(0xFF7850C8)), // lavender
  (bg: Color(0xFFFFFCE8), fg: Color(0xFF987A30)), // butter
  (bg: AppColors.brandLight, fg: AppColors.brandDark), // sage (brand)
  (bg: Color(0xFFE8F4FF), fg: Color(0xFF2A82B8)), // powder blue
];

({Color bg, Color fg}) _paletteFor(String initials) {
  if (initials.isEmpty) return _kPalette[6];
  return _kPalette[initials.codeUnitAt(0) % _kPalette.length];
}

Widget _genLetter(String initials, double radius) {
  final p = _paletteFor(initials);
  return CircleAvatar(
    radius: radius,
    backgroundColor: p.bg,
    child: Text(
      initials,
      style: TextStyle(
        fontFamily: _kFont,
        fontSize: radius * 0.5,
        fontWeight: FontWeight.w600,
        color: p.fg,
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Status Avatar — letter avatar + bottom-right presence dot
// ─────────────────────────────────────────────────────────────────────────────

class _StatusAvatar extends StatelessWidget {
  const _StatusAvatar({
    required this.initials,
    required this.radius,
    required this.status,
    required this.ringColor,
    this.onTap,
  });

  final String initials;
  final double radius;
  final _Status status;
  final Color ringColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _letter(initials, radius),
          Positioned(
            bottom: 1,
            right: 1,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _statusColor(status),
                border: Border.all(color: ringColor, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Avatar Stack — Vercel-style overlapping group
// ─────────────────────────────────────────────────────────────────────────────

class _StackItem {
  const _StackItem({
    required this.initials,
    required this.bg,
    required this.fg,
  });
  final String initials;
  final Color bg;
  final Color fg;
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({
    required this.items,
    required this.ringColor,
    this.radius = 20.0,
    this.onTap,
  });

  final List<_StackItem> items;
  final Color ringColor;
  final double radius;
  final VoidCallback? onTap;

  static const _kRingThickness = 1.5;

  double get _d => (radius + _kRingThickness) * 2;
  double get _step => _d - radius * 0.62;

  @override
  Widget build(BuildContext context) {
    const maxVisible = 4;
    final visible = items.take(maxVisible).toList();
    final extra = items.length - maxVisible;
    final hasExtra = extra > 0;
    final count = visible.length + (hasExtra ? 1 : 0);
    final totalW = _d + (count - 1) * _step;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: totalW,
        height: _d,
        child: Stack(
          children: [
            if (hasExtra)
              Positioned(
                left: visible.length * _step,
                child: _overflowRing(extra),
              ),
            for (int i = visible.length - 1; i >= 0; i--)
              Positioned(
                left: i * _step,
                child: _avatarRing(visible[i]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _avatarRing(_StackItem item) => Container(
        width: _d,
        height: _d,
        decoration: BoxDecoration(shape: BoxShape.circle, color: ringColor),
        alignment: Alignment.center,
        child: CircleAvatar(
          radius: radius,
          backgroundColor: item.bg,
          child: Text(
            item.initials,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: radius * 0.5,
              fontWeight: FontWeight.w600,
              color: item.fg,
            ),
          ),
        ),
      );

  Widget _overflowRing(int extra) {
    final isLight = ringColor.computeLuminance() > 0.5;
    final chipBg = isLight ? AppColors.grey : const Color(0xFF4A5154);
    final chipFg = isLight ? AppColors.greyDark : AppColors.grey;
    return Container(
      width: _d,
      height: _d,
      decoration: BoxDecoration(shape: BoxShape.circle, color: ringColor),
      alignment: Alignment.center,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: chipBg,
        child: Text(
          '+$extra',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: radius * 0.45,
            fontWeight: FontWeight.w700,
            color: chipFg,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Editable Avatar — camera badge idle + upload-in-progress overlay
// ─────────────────────────────────────────────────────────────────────────────

class _EditableAvatar extends StatefulWidget {
  const _EditableAvatar({
    required this.radius,
    required this.initials,
    this.showBadge = true,
  });
  final double radius;
  final String initials;
  final bool showBadge;

  @override
  State<_EditableAvatar> createState() => _EditableAvatarState();
}

class _EditableAvatarState extends State<_EditableAvatar> {
  bool _uploading = false;

  Future<void> _tap() async {
    if (_uploading) return;
    setState(() => _uploading = true);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (mounted) setState(() => _uploading = false);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _uploading ? null : _tap,
      child: Stack(
        clipBehavior: Clip.none, // allows badge to extend beyond small avatar bounds
        children: [
          _letter(widget.initials, widget.radius),
          if (_uploading)
            Positioned.fill(
              child: ClipOval(
                child: Container(
                  color: Colors.black38,
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: AppColors.white,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),
            )
          else if (widget.showBadge)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.brand,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  size: 16,
                  color: AppColors.black,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Club logo helpers — mirrors club_card.dart exactly
// ─────────────────────────────────────────────────────────────────────────────

Color _catColor(String cat) => switch (cat) {
      'Academic' => const Color(0xFF82B8F0), // pastel blue
      'Sports' => const Color(0xFF7AD4B0),   // pastel mint
      'Arts' => const Color(0xFFF0C878),     // pastel amber
      'Cultural' => const Color(0xFFF0A0A0), // pastel coral
      _ => const Color(0xFFC0A0F0),          // pastel lavender
    };

IconData _catIcon(String cat) => switch (cat) {
      'Academic' => Icons.school_rounded,
      'Sports' => Icons.sports_soccer_rounded,
      'Arts' => Icons.palette_rounded,
      'Cultural' => Icons.diversity_3_rounded,
      _ => Icons.groups_rounded,
    };

Widget _clubLogo({String? imageUrl, required String category}) {
  final color = _catColor(category);
  return Container(
    width: 56,
    height: 56,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
    ),
    child: imageUrl != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, e, s) => Center(
                child: Icon(_catIcon(category), color: color, size: 28),
              ),
            ),
          )
        : Center(
            child: Icon(_catIcon(category), color: color, size: 28),
          ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Floating avatar — mirrors club_detail_screen.dart (avatar over cover photo)
// ─────────────────────────────────────────────────────────────────────────────

Widget _floatingAvatar({String? initials, String? imageUrl, required Color ringColor}) =>
    Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: CircleAvatar(
        radius: 40,
        backgroundColor: AppColors.brandLight,
        backgroundImage: imageUrl != null ? NetworkImage(imageUrl) : null,
        child: initials != null
            ? Text(
                initials,
                style: const TextStyle(
                  fontFamily: _kFont,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand, // live app uses brand not brandDark here
                ),
              )
            : null,
      ),
    );

// ─────────────────────────────────────────────────────────────────────────────
// Preview screen
// ─────────────────────────────────────────────────────────────────────────────

class PreviewAvatars extends StatefulWidget {
  const PreviewAvatars({super.key});

  @override
  State<PreviewAvatars> createState() => _PreviewAvatarsState();
}

class _PreviewAvatarsState extends State<PreviewAvatars> {
  final _statuses = List.of([_Status.online, _Status.away, _Status.offline]);

  void _cycle(int i) => setState(
        () => _statuses[i] = _Status.values[(_statuses[i].index + 1) % 3],
      );

  // Uses the same generated palette so the stack preview is consistent
  // with how avatars look across the app
  static const _kMembers = <_StackItem>[
    _StackItem(initials: 'AR', bg: Color(0xFFEAF0FF), fg: Color(0xFF4E78C8)),
    _StackItem(initials: 'DL', bg: Color(0xFFE2FAF0), fg: Color(0xFF2A9460)),
    _StackItem(initials: 'SJ', bg: Color(0xFFFEEEF6), fg: Color(0xFFC84888)),
    _StackItem(initials: 'KW', bg: Color(0xFFF0ECFF), fg: Color(0xFF7850C8)),
    _StackItem(initials: 'MF', bg: Color(0xFFFFFCE8), fg: Color(0xFF987A30)),
    _StackItem(initials: 'RN', bg: AppColors.brandLight, fg: AppColors.brandDark),
    _StackItem(initials: 'YT', bg: Color(0xFFE8F4FF), fg: Color(0xFF2A82B8)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: dsAppBar('Avatars'),
      backgroundColor: AppColors.white,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Section 1: Size scale ────────────────────────────────────────
          const DsSection(
            'Size Scale',
            rules: [
              'r14 — AI assistant chat bubbles · inline avatars',
              'r18 — event registration lists · digital ID secondary',
              'r22 — leader application lists · member tile rows',
              'r30 — club card headers · section leads',
              'r44 — profile screen hero',
              'r54 — digital ID card front · largest avatar in the codebase',
              'Always CircleAvatar — square only for club logos (see Club Logos section)',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(label: 'r14', child: _letter('AR', 14)),
                DsSpecimen(label: 'r18', child: _letter('AR', 18)),
                DsSpecimen(label: 'r22', child: _letter('AR', 22)),
                DsSpecimen(label: 'r30', child: _letter('AR', 30)),
                DsSpecimen(label: 'r44', child: _letter('AR', 44)),
                DsSpecimen(label: 'r54', child: _letter('AR', 54)),
              ],
            ),
          ),

          // ── Section 2: Fallback types ────────────────────────────────────
          const DsSection(
            'Fallback Types',
            rules: [
              'Single-user contexts use brandLight bg · brandDark initials/icon',
              'Initials: first letter of first name + first letter of last name',
              'Photo: CachedNetworkImageProvider from Supabase Storage URL',
              'Fallback chain: photo → letter initials — never leave blank',
              'Multi-user contexts use generated colors (see Generated Colors)',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(label: 'Letter', child: _letter('AR', 28)),
                DsSpecimen(
                  label: 'Icon',
                  child: const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.brandLight,
                    child: Icon(
                      Icons.camera_alt_outlined,
                      size: 20,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
                DsSpecimen(
                  label: 'Photo',
                  child: const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.brandLight,
                    backgroundImage:
                        NetworkImage('https://i.pravatar.cc/150?img=3'),
                  ),
                ),
                DsSpecimen(label: 'Photo → fallback', child: _letter('JD', 28)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DsDarkSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(label: 'Letter', onDark: true, child: _letter('AR', 28)),
                DsSpecimen(
                  label: 'Icon',
                  onDark: true,
                  child: const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.brandLight,
                    child: Icon(
                      Icons.camera_alt_outlined,
                      size: 20,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
                DsSpecimen(
                  label: 'Photo',
                  onDark: true,
                  child: const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.brandLight,
                    backgroundImage:
                        NetworkImage('https://i.pravatar.cc/150?img=3'),
                  ),
                ),
              ],
            ),
          ),

          // ── Section 3: Generated colors ─────────────────────────────────
          const DsSection(
            'Generated Colors',
            rules: [
              '8 pastel pairs · index = firstInitial.codeUnitAt(0) % 8',
              'Deterministic: same person always gets the same color across every screen',
              'Use wherever multiple users appear together — lists, stacks, comment threads',
              'Single-user contexts (profile hero, digital ID) stay on brandLight/brandDark',
              'Backgrounds are near-white tints · foregrounds are muted mid-tones',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                for (final pair in [
                  ('AR', 'A · blue'),
                  ('BK', 'B · green'),
                  ('CJ', 'C · pink'),
                  ('DM', 'D · purple'),
                  ('EL', 'E · amber'),
                  ('FN', 'F · teal'),
                  ('GO', 'G · brand'),
                  ('HW', 'H · sky'),
                ])
                  DsSpecimen(
                    label: pair.$2,
                    child: _genLetter(pair.$1, 22),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DsDarkSurface(
            child: DsSpecimenRow(
              children: [
                for (final pair in [
                  ('AR', 'A'),
                  ('BK', 'B'),
                  ('CJ', 'C'),
                  ('DM', 'D'),
                  ('EL', 'E'),
                  ('FN', 'F'),
                  ('GO', 'G'),
                  ('HW', 'H'),
                ])
                  DsSpecimen(
                    label: pair.$2,
                    onDark: true,
                    child: _genLetter(pair.$1, 22),
                  ),
              ],
            ),
          ),

          // ── Section 4: Status indicators ────────────────────────────────
          const DsSection(
            'Status Indicators',
            rules: [
              'Presence dot: 12px · 2px ring · bottom-right corner',
              'Online: AppColors.success · Away: AppColors.warning · Offline: AppColors.grey',
              'Ring color always mirrors surface bg — white on light, black on dark',
              'Tap to cycle (demo) — production: driven by Supabase Realtime presence',
              'Visibility dot (private post): 10px · greyDark · 1.5px white border',
              'Visibility dot is semantic only — do not use interchangeably with presence',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                for (int i = 0; i < 3; i++)
                  DsSpecimen(
                    label: _statusLabel(_statuses[i]),
                    child: _StatusAvatar(
                      initials: ['AR', 'DL', 'SJ'][i],
                      radius: 28,
                      status: _statuses[i],
                      ringColor: AppColors.white,
                      onTap: () => _cycle(i),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DsDarkSurface(
            child: DsSpecimenRow(
              children: [
                for (int i = 0; i < 3; i++)
                  DsSpecimen(
                    label: _statusLabel(_statuses[i]),
                    onDark: true,
                    child: _StatusAvatar(
                      initials: ['AR', 'DL', 'SJ'][i],
                      radius: 28,
                      status: _statuses[i],
                      ringColor: AppColors.black,
                      onTap: () => _cycle(i),
                    ),
                  ),
              ],
            ),
          ),

          // ── Visibility dot ───────────────────────────────────────────────
          const SizedBox(height: 12),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(
                  label: 'Private post',
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _letter('CS', 20),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.greyDark,
                            border: Border.all(
                              color: AppColors.white,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                DsSpecimen(
                  label: 'Public post (no dot)',
                  child: _letter('CS', 20),
                ),
              ],
            ),
          ),

          // ── Section 5: Avatar groups ─────────────────────────────────────
          const DsSection(
            'Avatar Groups',
            rules: [
              '1.5px ring matches surface bg — the invisible gap trick, same as status dots',
              'Ring: white on light · black on dark',
              'Max 4 visible · overflow = +N chip · grey fill on light · surfaceDark on dark',
              'Avatar colors use the generated palette — each person distinct at a glance',
              'Used in event participant rows · club member counts · presence marking screen',
              'Tap the group to reveal total count via AppToast',
            ],
          ),
          DsLightSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsSpecimen(
                  label: '3 members',
                  child: _AvatarStack(
                    items: _kMembers.take(3).toList(),
                    ringColor: AppColors.white,
                    radius: 20,
                    onTap: () => AppToast.showInfo(context, '3 members'),
                  ),
                ),
                const SizedBox(height: 20),
                DsSpecimen(
                  label: '7 members · max 4 visible → +3',
                  child: _AvatarStack(
                    items: _kMembers,
                    ringColor: AppColors.white,
                    radius: 20,
                    onTap: () => AppToast.showInfo(context, '7 members total'),
                  ),
                ),
                const SizedBox(height: 20),
                DsSpecimen(
                  label: 'sm · r14',
                  child: _AvatarStack(
                    items: _kMembers.take(5).toList(),
                    ringColor: AppColors.white,
                    radius: 14,
                    onTap: () => AppToast.showInfo(context, '5 members'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DsDarkSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsSpecimen(
                  label: '7 members · max 4 visible → +3',
                  onDark: true,
                  child: _AvatarStack(
                    items: _kMembers,
                    ringColor: AppColors.black,
                    radius: 20,
                    onTap: () => AppToast.showInfo(context, '7 members total'),
                  ),
                ),
                const SizedBox(height: 20),
                DsSpecimen(
                  label: 'sm · r14',
                  onDark: true,
                  child: _AvatarStack(
                    items: _kMembers.take(5).toList(),
                    ringColor: AppColors.black,
                    radius: 14,
                    onTap: () => AppToast.showInfo(context, '5 members'),
                  ),
                ),
              ],
            ),
          ),

          // ── Section 5: Club logos ────────────────────────────────────────
          const DsSection(
            'Club Logos',
            rules: [
              '56×56 · ClipRRect radius 14 — square, NOT CircleAvatar',
              'Background: pastel category color at 22% opacity · 1px border at 35% opacity',
              'Fallback: category icon in full category color — Academic/Sports/Arts/Cultural/default',
              'Photo: Image.network clipped to radius 14 · errorBuilder falls back to icon',
              'Only club entities use this shape — all student/user avatars stay circular',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(
                  label: 'Academic',
                  child: _clubLogo(category: 'Academic'),
                ),
                DsSpecimen(
                  label: 'Sports',
                  child: _clubLogo(category: 'Sports'),
                ),
                DsSpecimen(
                  label: 'Arts',
                  child: _clubLogo(category: 'Arts'),
                ),
                DsSpecimen(
                  label: 'Cultural',
                  child: _clubLogo(category: 'Cultural'),
                ),
                DsSpecimen(
                  label: 'Default',
                  child: _clubLogo(category: 'Other'),
                ),
                DsSpecimen(
                  label: 'Photo',
                  child: _clubLogo(
                    imageUrl: 'https://picsum.photos/seed/club/56/56',
                    category: 'Sports',
                  ),
                ),
              ],
            ),
          ),

          // ── Floating avatar (club detail) ────────────────────────────────
          const DsSection(
            'Floating Avatar',
            rules: [
              'r40 · 3px ring matching page bg · boxShadow Colors.black12 blur 8 offset y2',
              'Ring separates the avatar from the cover image; shadow adds depth',
              'Fallback text: AppColors.brand (not brandDark) — softer on the light page bg',
              'Ring color = page bg — same invisible gap principle as stacks and status dots',
              'Used exclusively on club detail screen: avatar floats over the cover photo',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(
                  label: 'Letter fallback',
                  child: _floatingAvatar(initials: 'CS', ringColor: AppColors.white),
                ),
                DsSpecimen(
                  label: 'Photo',
                  child: _floatingAvatar(
                    imageUrl: 'https://i.pravatar.cc/150?img=5',
                    ringColor: AppColors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DsDarkSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(
                  label: 'Over dark cover',
                  onDark: true,
                  child: _floatingAvatar(initials: 'CS', ringColor: AppColors.black),
                ),
                DsSpecimen(
                  label: 'Photo · over dark',
                  onDark: true,
                  child: _floatingAvatar(
                    imageUrl: 'https://i.pravatar.cc/150?img=5',
                    ringColor: AppColors.black,
                  ),
                ),
              ],
            ),
          ),

          // ── Section 6: Editable avatar ───────────────────────────────────
          const DsSection(
            'Editable Avatar',
            rules: [
              'Large variant (r44+): camera_alt badge · brand fill · 2px white ring · bottom-right',
              'Small variant (r28): no badge — tap the avatar itself to trigger picker',
              'Uploading state: ClipOval black38 overlay · white CircularProgressIndicator strokeWidth 2',
              'Non-tappable during upload (onTap: null) — prevents double-tap',
              'Tap to simulate pick + upload · auto-resets after 1.8s',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(
                  label: 'Tap to upload',
                  child: _EditableAvatar(radius: 44, initials: 'AR'),
                ),
                DsSpecimen(
                  label: 'r28 — tap to upload',
                  child: _EditableAvatar(radius: 28, initials: 'SK', showBadge: false),
                ),
              ],
            ),
          ),

          // ── Section 7: AI / Bot avatar ───────────────────────────────────
          const DsSection(
            'AI / Bot Avatar',
            rules: [
              'All AI context avatars: r16 · brandLight bg · brandDark icon · size 18',
              'Chat bubble: smart_toy_outlined — left side of non-user messages only',
              'Club recommendation: Icons.group · Event recommendation: Icons.event',
              'Human senders always use letter initials — never the bot icon',
            ],
          ),
          DsLightSurface(
            child: DsSpecimenRow(
              children: [
                DsSpecimen(
                  label: 'AI · r16',
                  child: const CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.brandLight,
                    child: Icon(
                      Icons.smart_toy_outlined,
                      size: 18,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
                DsSpecimen(
                  label: 'User · r16',
                  child: _letter('AR', 16),
                ),
                DsSpecimen(
                  label: 'Club rec · r16',
                  child: const CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.brandLight,
                    child: Icon(Icons.group, size: 18, color: AppColors.brandDark),
                  ),
                ),
                DsSpecimen(
                  label: 'Event rec · r16',
                  child: const CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.brandLight,
                    child: Icon(Icons.event, size: 18, color: AppColors.brandDark),
                  ),
                ),
                // Show in context: AI bubble pairing
                DsSpecimen(
                  label: 'Chat pairing',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.brandLight,
                        child: Icon(
                          Icons.smart_toy_outlined,
                          size: 18,
                          color: AppColors.brandDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.brandLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          "Here's what I found...",
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 12,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
