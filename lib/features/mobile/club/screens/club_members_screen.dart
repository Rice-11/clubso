library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/club_membership_model.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';
import 'manage_member_sheet.dart';

class ClubMembersScreen extends ConsumerStatefulWidget {
  const ClubMembersScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubMembersScreen> createState() => _ClubMembersScreenState();
}

class _ClubMembersScreenState extends ConsumerState<ClubMembersScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openManageSheet(
    ClubMembershipModel m,
    MembershipRole viewerRole,
    String myProfileId,
    String clubName,
  ) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ManageMemberSheet(
        membership: m,
        clubId: widget.clubId,
        clubName: clubName,
        viewerRole: viewerRole,
        viewerProfileId: myProfileId,
      ),
    );

    // Invalidate immediately so the list reflects the change without a manual pull-to-refresh.
    if (changed == true) {
      ref.invalidate(clubMembersProvider(widget.clubId));
      // Also refresh the club detail so the member count updates.
      ref.invalidate(clubDetailProvider(widget.clubId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(clubMembersProvider(widget.clubId));
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    final myMembershipAsync = profile != null
        ? ref.watch(
            clubMembershipProvider((
              clubId: widget.clubId,
              profileId: profile.profileId,
            )),
          )
        : null;
    final myMembership = myMembershipAsync?.asData?.value;
    final canManage = myMembership?.role.isLeadership == true;
    final clubAsync = ref.watch(clubDetailProvider(widget.clubId));
    final clubName = clubAsync.asData?.value.name ?? 'Club';

    return Scaffold(
      appBar: AppBar(title: const Text('Members')),
      body: membersAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load members',
            style: theme.textTheme.bodyLarge,
          ),
        ),
        data: (members) {
          // Client-side filter by name or email.
          final filtered = _query.isEmpty
              ? members
              : members.where((m) {
                  final q = _query.toLowerCase();
                  return (m.memberName?.toLowerCase().contains(q) ?? false) ||
                      (m.memberEmail?.toLowerCase().contains(q) ?? false);
                }).toList();

          return Column(
            children: [
              // ── Search bar ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search members…',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(50)),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(50)),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(50)),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                  ),
                ),
              ),

              // ── Count label ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Row(
                  children: [
                    Text(
                      _query.isEmpty
                          ? '${members.length} member${members.length == 1 ? '' : 's'}'
                          : '${filtered.length} of ${members.length}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
              ),

              // ── List ──────────────────────────────────────────────────
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          _query.isEmpty
                              ? 'No members yet'
                              : 'No members match "$_query"',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.brand,
                        onRefresh: () async =>
                            ref.invalidate(clubMembersProvider(widget.clubId)),
                        child: ListView.builder(
                          cacheExtent: 3000.0,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final m = filtered[i];
                            return ListTile(
                              onTap: m.profileId.isNotEmpty
                                  ? () => context.pushNamed(
                                      RouteNames.publicProfile,
                                      pathParameters: {'id': m.profileId},
                                    )
                                  : null,
                              leading: CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.brandLight,
                                backgroundImage: m.memberAvatarUrl != null
                                    ? CachedNetworkImageProvider(
                                        m.memberAvatarUrl!,
                                      )
                                    : null,
                                child: m.memberAvatarUrl == null
                                    ? Text(
                                        (m.memberName?.isNotEmpty == true)
                                            ? m.memberName![0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.brand,
                                        ),
                                      )
                                    : null,
                              ),
                              title: Text(
                                m.memberName ?? 'Member',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                m.memberEmail ?? '',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.greyDark,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _RoleChip(role: m.role),
                                  if (canManage &&
                                      m.profileId != profile?.profileId) ...[
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.more_vert,
                                        color: AppColors.greyDark,
                                      ),
                                      onPressed: () => _openManageSheet(
                                        m,
                                        myMembership!.role,
                                        profile!.profileId,
                                        clubName,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role});

  final MembershipRole role;

  @override
  Widget build(BuildContext context) {
    final isLeader = role.isLeadership;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: (isLeader ? AppColors.brand : AppColors.grey).withValues(
          alpha: 0.15,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        role.displayName,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isLeader ? AppColors.brandDark : AppColors.greyDark,
        ),
      ),
    );
  }
}
