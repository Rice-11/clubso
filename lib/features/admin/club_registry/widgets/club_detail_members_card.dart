/// Club Detail Modal — Members card with search and scrollable list.
///
/// Extracted from `club_detail_modal.dart` to reduce file size.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/club_detail_providers.dart';
import 'club_detail_tokens.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Members card
// ─────────────────────────────────────────────────────────────────────────────

class ClubDetailMembersCard extends ConsumerStatefulWidget {
  const ClubDetailMembersCard({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubDetailMembersCard> createState() =>
      _ClubDetailMembersCardState();
}

class _ClubDetailMembersCardState
    extends ConsumerState<ClubDetailMembersCard> {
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

    return ClubDetailCard(
      padding: EdgeInsets.zero,
      expand: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              children: [
                const Text(
                  'Members',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kDetailText,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 160,
                  height: 32,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v.toLowerCase()),
                    style: const TextStyle(fontSize: 12, color: kDetailText),
                    decoration: InputDecoration(
                      hintText: 'Search',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: kDetailSubtext.withValues(alpha: 0.6),
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 14,
                        color: kDetailSubtext.withValues(alpha: 0.6),
                      ),
                      filled: true,
                      fillColor: kDetailCardHigh.withValues(alpha: 0.5),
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
                        borderSide: BorderSide(
                          color: kDetailBrand.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: kDetailDivider),

          // ── Scrollable list ───────────────────────────────────────────────
          membersAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(
                  color: kDetailBrand,
                  strokeWidth: 2,
                ),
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
                      style: TextStyle(color: kDetailSubtext, fontSize: 13),
                    ),
                  ),
                );
              }

              // Sort by role priority
              final sorted = [...rawMembers]
                ..sort(
                  (a, b) => rolePriority(a.role).compareTo(rolePriority(b.role)),
                );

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

              return Expanded(
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: kDetailDivider),
                  itemBuilder: (_, i) {
                    final m = filtered[i];
                    final isLeader = rolePriority(m.role) < 3;
                    return _MemberRow(member: m, isLeader: isLeader);
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Member row
// ─────────────────────────────────────────────────────────────────────────────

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
          CircleAvatar(
            radius: 18,
            backgroundColor: isLeader
                ? kDetailBrand.withValues(alpha: 0.18)
                : kDetailCardHigh,
            backgroundImage: member.avatarUrl != null
                ? NetworkImage(member.avatarUrl!)
                : null,
            child: member.avatarUrl == null
                ? Text(
                    member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isLeader ? kDetailBrand : kDetailSubtext,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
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
                    color: kDetailText,
                  ),
                ),
                if (member.role != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    formatRole(member.role!),
                    style: const TextStyle(
                      fontSize: 11,
                      color: kDetailSubtext,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isLeader)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: kDetailBrand.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: kDetailBrand.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Text(
                formatRole(member.role!),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: kDetailBrand,
                  letterSpacing: 0.3,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
