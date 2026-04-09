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
import '../widgets/club_detail_banner.dart';
import '../widgets/club_detail_documents_card.dart';
import '../widgets/club_detail_events_card.dart';
import '../widgets/club_detail_members_card.dart';
import '../widgets/club_detail_tokens.dart';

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
      backgroundColor: kDetailBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: clubAsync.when(
        loading: () => const SizedBox(
          width: 600,
          height: 400,
          child: Center(
            child: CircularProgressIndicator(color: kDetailBrand),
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
                    style: TextStyle(color: kDetailSubtext),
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
          ClubDetailBanner(club: club),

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
                          ClubDetailMembersCard(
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
                          ClubDetailEventsCard(
                            clubId: clubId,
                            page: _eventPage,
                            onPrev: () =>
                                setState(() => _eventPage = (_eventPage - 1).clamp(0, 999)),
                            onNext: () =>
                                setState(() => _eventPage = _eventPage + 1),
                          ),
                          const SizedBox(height: 16),
                          ClubDetailDocumentsCard(clubId: clubId),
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
// Description card (small — stays in main file)
// ─────────────────────────────────────────────────────────────────────────────

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    final desc = club.description;
    final hasDesc = desc != null && desc.isNotEmpty;

    return ClubDetailCard(
      child: Text(
        hasDesc ? desc : 'No description provided.',
        style: TextStyle(
          fontSize: 13,
          color: hasDesc ? kDetailSubtext : kDetailSubtext.withValues(alpha: 0.5),
          height: 1.6,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats card (small — stays in main file)
// ─────────────────────────────────────────────────────────────────────────────

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    return ClubDetailCard(
      child: Column(
        children: [
          _StatRow(
            icon: Icons.people_alt_outlined,
            label: 'Members',
            value: '${club.memberCount ?? 0}',
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: kDetailDivider),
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
            color: kDetailBrand.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: kDetailBrand),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: kDetailSubtext,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kDetailText,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
