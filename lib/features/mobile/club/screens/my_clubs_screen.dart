library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../models/club_membership_model.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

class MyClubsScreen extends ConsumerStatefulWidget {
  const MyClubsScreen({super.key});

  @override
  ConsumerState<MyClubsScreen> createState() => _MyClubsScreenState();
}

class _MyClubsScreenState extends ConsumerState<MyClubsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    final profile = ref.read(profileProvider).profile;
    if (profile != null) {
      ref.read(myClubsProvider.notifier).load(profile.profileId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).profile;
    final state = ref.watch(myClubsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My Clubs')),
      body: profile == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
          : state.isLoading && state.memberships.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
          : state.memberships.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.group_outlined,
                    size: 64,
                    color: AppColors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'You haven\'t joined any clubs yet',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.goNamed(RouteNames.discover),
                    child: const Text('Discover Clubs'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () async => _load(),
              color: AppColors.brand,
              child: _MyClubsBody(
                memberships: state.memberships,
                profileId: profile.profileId,
              ),
            ),
    );
  }
}

class _MyClubsBody extends ConsumerWidget {
  const _MyClubsBody({
    required this.memberships,
    required this.profileId,
  });

  final List<ClubMembershipModel> memberships;
  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'My Clubs',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        for (final m in memberships) _MembershipCard(membership: m),
      ],
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.membership});

  final ClubMembershipModel membership;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLeader = membership.role.isLeadership;
    final isExco = membership.role.isExco;
    final accentColor = isLeader
        ? AppColors.award
        : isExco
        ? AppColors.brand
        : AppColors.greyDark;

    return GestureDetector(
      onTap: () => context.pushNamed(
        RouteNames.clubDetail,
        pathParameters: {'id': membership.clubId},
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey),
        ),
        child: Row(
          children: [
            // Colored left accent bar
            Container(
              width: 4,
              height: 80,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Club logo
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.brandLight,
              backgroundImage: membership.clubLogoUrl != null
                  ? CachedNetworkImageProvider(membership.clubLogoUrl!)
                  : null,
              child: membership.clubLogoUrl == null
                  ? Text(
                      (membership.clubName?.isNotEmpty == true)
                          ? membership.clubName![0]
                          : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.brand,
                        fontSize: 18,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            // Text info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      membership.clubName ?? 'Club',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      membership.clubCategory ?? '',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _RoleBadge(role: membership.role),
                        const SizedBox(width: 8),
                        Text(
                          'Since ${DateFormat('MMM yyyy').format(membership.joinedAt)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right, color: AppColors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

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
