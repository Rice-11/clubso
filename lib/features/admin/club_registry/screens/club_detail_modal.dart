/// Club Detail Modal — Admin view for individual club information.
///
/// Dark-themed full-width dialog matching the admin dashboard aesthetic.
/// Left column: description + members. Right column: stats + events + docs.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/club_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/club_detail_providers.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

/// Dark background matching the admin dashboard.
const _kBg = Color(0xFF2D3436);

/// Slightly elevated card surface.
const _kCard = Color(0xFF3D4448);

/// Elevated card surface (lighter).
const _kCardHigh = Color(0xFF464D52);

/// Dividers / subtle borders.
const _kDivider = Color(0xFF4A5154);

/// Primary text.
const _kText = AppColors.white;

/// Secondary / subtitle text.
const _kSubtext = Color(0xFFB2BEC3);

/// Brand green accent.
const _kBrand = AppColors.brand;
const _kBrandDark = AppColors.brandDark;

/// Role priority: president=0, treasurer=1, secretary=2, officer=3, member=4.
int _rolePriority(String? role) => switch (role?.toLowerCase()) {
  'president' => 0,
  'treasurer' => 1,
  'secretary' => 2,
  'officer' => 3,
  _ => 4,
};

String _formatRole(String role) => switch (role.toLowerCase()) {
  'president' => 'President',
  'treasurer' => 'Treasurer',
  'secretary' => 'Secretary',
  'officer' => 'Officer',
  'member' => 'Member',
  _ => role[0].toUpperCase() + role.substring(1),
};

// ─────────────────────────────────────────────────────────────────────────────
// Entry-point widget
// ─────────────────────────────────────────────────────────────────────────────

class ClubDetailModal extends ConsumerWidget {
  const ClubDetailModal({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(clubDetailProvider(clubId));

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      backgroundColor: _kBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: clubAsync.when(
        loading: () => const SizedBox(
          width: 600,
          height: 400,
          child: Center(
            child: CircularProgressIndicator(color: _kBrand),
          ),
        ),
        error: (err, _) => SizedBox(
          width: 600,
          height: 300,
          child: Center(
            child: Text(
              'Error loading club: $err',
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ),
        data: (club) => club == null
            ? const SizedBox(
                width: 600,
                height: 300,
                child: Center(
                  child: Text(
                    'Club not found',
                    style: TextStyle(color: _kSubtext),
                  ),
                ),
              )
            : _ClubDetailBody(club: club, clubId: clubId),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Body
// ─────────────────────────────────────────────────────────────────────────────

class _ClubDetailBody extends ConsumerStatefulWidget {
  const _ClubDetailBody({required this.club, required this.clubId});

  final ClubModel club;
  final String clubId;

  @override
  ConsumerState<_ClubDetailBody> createState() => _ClubDetailBodyState();
}

class _ClubDetailBodyState extends ConsumerState<_ClubDetailBody> {
  bool _showAllMembers = false;
  int _eventPage = 0;

  ClubModel get club => widget.club;
  String get clubId => widget.clubId;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final maxH = size.height * 0.92;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 1040,
        maxHeight: maxH,
      ),
      child: Column(
        children: [
          // ── Banner header ───────────────────────────────────────────────
          _BannerHeader(club: club),

          // ── Two-column body ─────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Left column: description + members ──────────────
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DescriptionCard(club: club),
                          const SizedBox(height: 16),
                          _MembersCard(
                            clubId: clubId,
                            showAll: _showAllMembers,
                            onToggleShowAll: () => setState(
                              () => _showAllMembers = !_showAllMembers,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 16),

                    // ── Right column: stats + events + docs ─────────────
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StatsCard(club: club),
                          const SizedBox(height: 16),
                          _EventsCard(
                            clubId: clubId,
                            page: _eventPage,
                            onPrev: () =>
                                setState(() => _eventPage = (_eventPage - 1).clamp(0, 999)),
                            onNext: () =>
                                setState(() => _eventPage = _eventPage + 1),
                          ),
                          const SizedBox(height: 16),
                          _DocumentsCard(clubId: clubId),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Banner / hero header
// ─────────────────────────────────────────────────────────────────────────────

class _BannerHeader extends StatelessWidget {
  const _BannerHeader({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A3A2F),
            Color(0xFF0D2419),
            Color(0xFF1E3D2A),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Subtle grid overlay for visual depth
          Positioned.fill(
            child: CustomPaint(painter: _GridPainter()),
          ),

          // Content: logo + name + badges
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _kCard,
                    border: Border.all(
                      color: _kBrand.withValues(alpha: 0.6),
                      width: 2.5,
                    ),
                    image: club.logoUrl != null
                        ? DecorationImage(
                            image: NetworkImage(club.logoUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: club.logoUrl == null
                      ? Center(
                          child: Text(
                            club.name.isNotEmpty
                                ? club.name[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: _kText,
                            ),
                          ),
                        )
                      : null,
                ),

                const SizedBox(height: 10),

                // Club name
                Text(
                  club.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                    letterSpacing: 0.2,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 8),

                // Status + category badges
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StatusBadge(status: club.status),
                    const SizedBox(width: 8),
                    _CategoryBadge(category: club.category),
                  ],
                ),
              ],
            ),
          ),

          // Close button
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: _kText, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.3),
                padding: const EdgeInsets.all(6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle dot-grid background painter for the banner.
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1;
    const step = 24.0;
    for (double x = 0; x < size.width; x += step) {
      for (double y = 0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Description card
// ─────────────────────────────────────────────────────────────────────────────

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    final desc = club.description;
    final hasDesc = desc != null && desc.isNotEmpty;

    return _Card(
      child: Text(
        hasDesc ? desc : 'No description provided.',
        style: TextStyle(
          fontSize: 13,
          color: hasDesc ? _kSubtext : _kSubtext.withValues(alpha: 0.5),
          height: 1.6,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Members card
// ─────────────────────────────────────────────────────────────────────────────

class _MembersCard extends ConsumerStatefulWidget {
  const _MembersCard({
    required this.clubId,
    required this.showAll,
    required this.onToggleShowAll,
  });

  final String clubId;
  final bool showAll;
  final VoidCallback onToggleShowAll;

  @override
  ConsumerState<_MembersCard> createState() => _MembersCardState();
}

class _MembersCardState extends ConsumerState<_MembersCard> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(clubMembersProvider(widget.clubId));

    return _Card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              children: [
                const Text(
                  'Members',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _kText,
                  ),
                ),
                const Spacer(),
                // Search
                SizedBox(
                  width: 160,
                  height: 32,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v.toLowerCase()),
                    style: const TextStyle(fontSize: 12, color: _kText),
                    decoration: InputDecoration(
                      hintText: 'Search',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: _kSubtext.withValues(alpha: 0.6),
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 14,
                        color: _kSubtext.withValues(alpha: 0.6),
                      ),
                      filled: true,
                      fillColor: _kCardHigh,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            BorderSide(color: _kBrand.withValues(alpha: 0.5)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: _kDivider),

          membersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: _kBrand, strokeWidth: 2),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Error: $err',
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
            data: (rawMembers) {
              if (rawMembers.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No members found.',
                      style: TextStyle(color: _kSubtext, fontSize: 13),
                    ),
                  ),
                );
              }

              // Sort by role priority
              final sorted = [...rawMembers]
                ..sort((a, b) =>
                    _rolePriority(a.role).compareTo(_rolePriority(b.role)));

              // Apply search filter
              final filtered = _query.isEmpty
                  ? sorted
                  : sorted
                      .where(
                        (m) =>
                            m.name.toLowerCase().contains(_query) ||
                            (m.role?.toLowerCase().contains(_query) ?? false),
                      )
                      .toList();

              // Split leaders vs regular members
              final leaders =
                  filtered.where((m) => _rolePriority(m.role) < 3).toList();
              const kExtra = 5;
              final others = filtered
                  .where((m) => _rolePriority(m.role) >= 3)
                  .toList();
              final visibleOthers =
                  widget.showAll ? others : others.take(kExtra).toList();
              final visible = [...leaders, ...visibleOthers];
              final hasMore = others.length > kExtra;

              return Column(
                children: [
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: _kDivider),
                    itemBuilder: (_, i) {
                      final m = visible[i];
                      final isLeader = _rolePriority(m.role) < 3;
                      return _MemberRow(
                        member: m,
                        isLeader: isLeader,
                      );
                    },
                  ),

                  // View All / Show More button
                  InkWell(
                    onTap: hasMore ? widget.onToggleShowAll : null,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _kBrandDark.withValues(alpha: 0.15),
                        border: const Border(
                          top: BorderSide(color: _kDivider),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            hasMore
                                ? (widget.showAll
                                    ? 'Show Less'
                                    : 'View All Members')
                                : 'View All Members',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _kBrand,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            widget.showAll && hasMore
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 16,
                            color: _kBrand,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.isLeader});

  final ClubMemberSummary member;
  final bool isLeader;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 18,
            backgroundColor:
                isLeader ? _kBrand.withValues(alpha: 0.25) : _kCardHigh,
            backgroundImage: member.avatarUrl != null
                ? NetworkImage(member.avatarUrl!)
                : null,
            child: member.avatarUrl == null
                ? Text(
                    member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isLeader ? _kBrand : _kSubtext,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),

          // Name + role subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isLeader ? FontWeight.w700 : FontWeight.w600,
                    color: _kText,
                  ),
                ),
                if (member.role != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    _formatRole(member.role!),
                    style: const TextStyle(
                      fontSize: 11,
                      color: _kSubtext,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Leader badge
          if (isLeader)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _kBrand.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _kBrand.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Text(
                _formatRole(member.role!),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _kBrand,
                  letterSpacing: 0.3,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats card (right column, top)
// ─────────────────────────────────────────────────────────────────────────────

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: [
          _StatRow(
            icon: Icons.people_alt_outlined,
            label: 'Members',
            value: '${club.memberCount ?? 0}',
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: _kDivider),
          const SizedBox(height: 10),
          _StatRow(
            icon: Icons.calendar_today_outlined,
            label: 'Created',
            value: club.createdAt != null
                ? DateFormat('MMM d, yyyy').format(club.createdAt!)
                : '—',
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _kBrand.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: _kBrand),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: _kSubtext,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Events card (with carousel pagination)
// ─────────────────────────────────────────────────────────────────────────────

class _EventsCard extends ConsumerWidget {
  const _EventsCard({
    required this.clubId,
    required this.page,
    required this.onPrev,
    required this.onNext,
  });

  final String clubId;
  final int page;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(clubEventsProvider(clubId));

    return _Card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                const Text(
                  'Recent Events',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _kText,
                  ),
                ),
                const Spacer(),
                // Prev / next
                _NavBtn(icon: Icons.chevron_left, onTap: page > 0 ? onPrev : null),
                const SizedBox(width: 4),
                _NavBtn(icon: Icons.chevron_right, onTap: onNext),
              ],
            ),
          ),

          const Divider(height: 1, color: _kDivider),

          eventsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: _kBrand, strokeWidth: 2),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Error: $e',
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
            data: (events) {
              if (events.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No events found.',
                      style: TextStyle(color: _kSubtext, fontSize: 13),
                    ),
                  ),
                );
              }

              final idx = page.clamp(0, events.length - 1);
              final event = events[idx];

              return Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: _kCardHigh,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _kDivider),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _kText,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 11,
                                  color: _kSubtext.withValues(alpha: 0.7),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('MMM d, yyyy').format(event.startTime),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _kSubtext,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  Icons.schedule_outlined,
                                  size: 11,
                                  color: _kSubtext.withValues(alpha: 0.7),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DateFormat('hh:mm a').format(event.startTime),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _kSubtext,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _EventStatusBadge(status: event.status),
                    ],
                  ),
                ),
              );
            },
          ),

          // View All Events button
          InkWell(
            onTap: () {},
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(
                color: _kBrandDark.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kBrand.withValues(alpha: 0.3)),
              ),
              child: const Center(
                child: Text(
                  'View All Events',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kBrand,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBtn extends StatelessWidget {
  const _NavBtn({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: enabled ? _kCardHigh : _kCard,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _kDivider),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? _kText : _kSubtext.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

class _EventStatusBadge extends StatelessWidget {
  const _EventStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status.toLowerCase()) {
      'approved' || 'published' => (AppColors.success, 'approved'),
      'pending_approval' => (AppColors.warning, 'pending'),
      'rejected' || 'cancelled' => (AppColors.danger, status),
      'completed' => (_kBrand, 'completed'),
      _ => (_kSubtext, status),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle_outline, size: 11, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Documents card
// ─────────────────────────────────────────────────────────────────────────────

class _DocumentsCard extends ConsumerWidget {
  const _DocumentsCard({required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(clubDocumentsProvider(clubId));

    return _Card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              'Documents',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
          ),

          const Divider(height: 1, color: _kDivider),

          docsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(color: _kBrand, strokeWidth: 2),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Error: $e',
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
            data: (docs) {
              if (docs.isEmpty) {
                // Empty state with illustration + upload button
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Folder illustration
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: _kBrand.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: const Icon(
                          Icons.folder_open_outlined,
                          size: 42,
                          color: _kBrand,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No documents uploaded.',
                        style: TextStyle(
                          fontSize: 13,
                          color: _kSubtext,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.upload_outlined, size: 14),
                        label: const Text(
                          'Upload File',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _kBrand,
                          side: BorderSide(
                            color: _kBrand.withValues(alpha: 0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: _kDivider),
                itemBuilder: (_, i) {
                  final doc = docs[i];
                  final name = doc['file_name'] as String? ?? 'Unnamed';
                  final type = doc['document_type'] as String? ?? 'Document';
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _kBrand.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.description_outlined,
                            size: 16,
                            color: _kBrand,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _kText,
                                ),
                              ),
                              Text(
                                type,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _kSubtext,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(
                            Icons.download_outlined,
                            size: 16,
                            color: _kSubtext,
                          ),
                          style: IconButton.styleFrom(
                            padding: const EdgeInsets.all(6),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared card container
// ─────────────────────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kDivider.withValues(alpha: 0.6)),
      ),
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Badge widgets
// ─────────────────────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status.toLowerCase()) {
      'active' => AppColors.success,
      'pending' => AppColors.warning,
      'suspended' || 'inactive' => const Color(0xFFEA580C),
      'dissolved' || 'ghost' => AppColors.danger,
      _ => _kSubtext,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Text(
        category,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppColors.info,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
