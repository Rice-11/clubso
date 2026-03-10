library;

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../edge/tflite_moderator/moderator.dart';
import '../models/club_application_model.dart';
import '../models/club_membership_model.dart';
import '../models/club_model.dart';
import '../providers/providers.dart';
import '../repositories/club_repository.dart';
import '../../profile/providers/profile_provider.dart';
import '../../social/providers/social_providers.dart';
import '../../social/widgets/post_card.dart';

class ClubDetailScreen extends ConsumerWidget {
  const ClubDetailScreen({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(clubDetailProvider(clubId));
    final profile = ref.watch(profileProvider).profile;

    return Scaffold(
      body: clubAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load club',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        data: (club) {
          final membershipAsync = profile != null
              ? ref.watch(
                  clubMembershipProvider((
                    clubId: clubId,
                    profileId: profile.profileId,
                  )),
                )
              : null;
          final pendingAppAsync = profile != null
              ? ref.watch(
                  clubApplicationForClubProvider((
                    clubId: clubId,
                    profileId: profile.profileId,
                  )),
                )
              : null;

          final membership = membershipAsync?.asData?.value;
          final isMember = membership?.status == MembershipStatus.active;
          final isManager = isMember && membership!.role.canManageClub;
          final pendingApp = pendingAppAsync?.asData?.value;

          return _ClubDetailBody(
            clubId: clubId,
            club: club,
            isMember: isMember,
            isManager: isManager,
            membership: membership,
            pendingApp: pendingApp,
            profileId: profile?.profileId,
            onRefresh: () {
              ref.invalidate(clubDetailProvider(clubId));
              if (profile != null) {
                ref.invalidate(
                  clubMembershipProvider((
                    clubId: clubId,
                    profileId: profile.profileId,
                  )),
                );
              }
            },
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Body — stateful so it can handle image uploads & description editing
// ─────────────────────────────────────────────────────────────────────────────

class _ClubDetailBody extends ConsumerStatefulWidget {
  const _ClubDetailBody({
    required this.clubId,
    required this.club,
    required this.isMember,
    required this.isManager,
    required this.membership,
    required this.pendingApp,
    required this.profileId,
    required this.onRefresh,
  });

  final String clubId;
  final ClubModel club;
  final bool isMember;
  final bool isManager;
  final ClubMembershipModel? membership;
  final ClubApplicationModel? pendingApp;
  final String? profileId;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_ClubDetailBody> createState() => _ClubDetailBodyState();
}

class _ClubDetailBodyState extends ConsumerState<_ClubDetailBody> {
  bool _uploadingBanner = false;
  bool _uploadingLogo = false;

  Future<void> _pickAndUpload({required bool isBanner}) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (isBanner) {
        _uploadingBanner = true;
      } else {
        _uploadingLogo = true;
      }
    });

    try {
      final file = File(picked.path);
      final url = await ClubRepository.instance.uploadClubImage(
        clubId: widget.clubId,
        file: file,
        type: isBanner ? 'banner' : 'logo',
      );
      await ClubRepository.instance.updateClubInfo(
        clubId: widget.clubId,
        bannerUrl: isBanner ? url : null,
        logoUrl: isBanner ? null : url,
      );
      widget.onRefresh();
      if (mounted) {
        AppToast.showSuccess(
          context,
          isBanner ? 'Banner updated' : 'Logo updated',
        );
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _uploadingBanner = false;
          _uploadingLogo = false;
        });
      }
    }
  }

  void _editDescription() {
    final controller = TextEditingController(text: widget.club.description);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _EditDescriptionSheet(
        controller: controller,
        onSave: (newDesc) async {
          final modResult = await Moderator.moderateText(newDesc);
          if (!modResult.isApproved) {
            if (mounted) {
              AppToast.showError(
                context,
                'Description couldn\'t be saved. Please review the content and try again.',
              );
            }
            return;
          }
          await ClubRepository.instance.updateClubInfo(
            clubId: widget.clubId,
            description: newDesc,
          );
          widget.onRefresh();
          if (mounted) AppToast.showSuccess(context, 'Description updated');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final club = widget.club;
    final isMember = widget.isMember;
    final isManager = widget.isManager;

    return Scaffold(
      bottomNavigationBar: isManager
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: FilledButton.icon(
                  onPressed: () => context.pushNamed(
                    RouteNames.clubDashboard,
                    pathParameters: {'id': widget.clubId},
                  ),
                  icon: const Icon(Icons.dashboard_outlined),
                  label: const Text('Club Dashboard'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandDark,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            )
          : null,
      body: DefaultTabController(
        length: 2,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            // ── Hero banner ───────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 240,
              pinned: true,
              forceElevated: innerBoxIsScrolled,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    club.bannerUrl != null
                        ? CachedNetworkImage(
                            imageUrl: club.bannerUrl!,
                            fit: BoxFit.cover,
                            color: Colors.black38,
                            colorBlendMode: BlendMode.darken,
                          )
                        : Container(color: AppColors.brandDark),
                    if (isManager)
                      Positioned(
                        bottom: 56, // above TabBar (~46px) + padding
                        right: 12,
                        child: GestureDetector(
                          onTap: _uploadingBanner
                              ? null
                              : () => _pickAndUpload(isBanner: true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: _uploadingBanner
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.camera_alt_outlined,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Edit Banner',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                if (kDebugMode)
                  IconButton(
                    icon: const Icon(Icons.build_outlined),
                    tooltip: 'DEV: Set role',
                    onPressed: () =>
                        _showDevSheet(context, widget.clubId, widget.profileId),
                  ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'Details'),
                  Tab(text: 'Posts'),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              // ── Tab 0: Details ──────────────────────────────────────────
              ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  const SizedBox(height: 20),
                  // Club identity row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: AppColors.brandLight,
                            backgroundImage: club.logoUrl != null
                                ? CachedNetworkImageProvider(club.logoUrl!)
                                : null,
                            child: club.logoUrl == null
                                ? Text(
                                    club.name[0],
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.brand,
                                    ),
                                  )
                                : null,
                          ),
                          if (isManager)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: _uploadingLogo
                                    ? null
                                    : () => _pickAndUpload(isBanner: false),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: AppColors.brandDark,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: _uploadingLogo
                                      ? const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 1.5,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.camera_alt,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              club.name,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                _StatusChip(status: club.status),
                                const SizedBox(width: 8),
                                Text(
                                  club.category,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.greyDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '${club.memberCount}',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.brand,
                            ),
                          ),
                          Text(
                            'Members',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.greyDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  // Description
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          club.description,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      if (isManager) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _editDescription,
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1),
                  const SizedBox(height: 20),
                  // Membership / application area
                  if (widget.isMember && widget.membership != null) ...[
                    _MembershipBanner(role: widget.membership!.role),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.pushNamed(
                              RouteNames.clubMembers,
                              pathParameters: {'id': widget.clubId},
                            ),
                            icon: const Icon(Icons.people_outlined),
                            label: const Text('Members'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.pushNamed(
                              RouteNames.clubEvents,
                              pathParameters: {'id': widget.clubId},
                            ),
                            icon: const Icon(Icons.event_outlined),
                            label: const Text('Events'),
                          ),
                        ),
                      ],
                    ),
                    if (!widget.membership!.role.isLeadership) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: () => _confirmLeaveClub(context, ref),
                          icon: const Icon(Icons.exit_to_app, size: 18),
                          label: const Text('Leave Club'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ] else if (widget.pendingApp != null)
                    _PendingApplicationBanner(
                      status: widget.pendingApp!.effectiveStatus,
                    )
                  else if (club.status == ClubStatus.active)
                    FilledButton.icon(
                      onPressed: () => context.pushNamed(
                        RouteNames.clubApply,
                        pathParameters: {'id': widget.clubId},
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Apply to Join'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: AppColors.black,
                      ),
                    ),
                  const SizedBox(height: 32),
                ],
              ),

              // ── Tab 1: Posts ────────────────────────────────────────────
              _ClubPostsTab(
                clubId: widget.clubId,
                isMember: isMember,
                isManager: isManager,
                profileId: widget.profileId,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLeaveClub(BuildContext ctx, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Club'),
        content: Text(
          'Are you sure you want to leave ${widget.club.name}? You will need to re-apply to rejoin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ClubRepository.instance.leaveClub(
        membershipId: widget.membership!.id,
        currentRole: widget.membership!.role,
      );
      if (!mounted) return;
      AppToast.showSuccess(context, 'You have left ${widget.club.name}');
      widget.onRefresh();
    } catch (e) {
      if (!mounted) return;
      AppToast.showError(context, e.toString());
    }
  }

  void _showDevSheet(BuildContext context, String clubId, String? profileId) {
    if (profileId == null) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DevRoleSheet(
        clubId: clubId,
        profileId: profileId,
        onDone: () {
          ref.invalidate(
            clubMembershipProvider((clubId: clubId, profileId: profileId)),
          );
          ref.invalidate(
            clubApplicationForClubProvider((
              clubId: clubId,
              profileId: profileId,
            )),
          );
          ref.invalidate(clubDetailProvider(clubId));
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Edit description bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _EditDescriptionSheet extends StatefulWidget {
  const _EditDescriptionSheet({required this.controller, required this.onSave});

  final TextEditingController controller;
  final Future<void> Function(String) onSave;

  @override
  State<_EditDescriptionSheet> createState() => _EditDescriptionSheetState();
}

class _EditDescriptionSheetState extends State<_EditDescriptionSheet> {
  bool _saving = false;

  Future<void> _save() async {
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(text);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      AppToast.showError(context, 'Failed to save: $e');
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Edit Description',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: widget.controller,
            maxLines: 5,
            minLines: 3,
            decoration: InputDecoration(
              hintText: 'Describe your club…',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.black,
                    ),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ── Membership banner ─────────────────────────────────────────────────────────

class _MembershipBanner extends StatelessWidget {
  const _MembershipBanner({required this.role});

  final MembershipRole role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.brandLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 16,
            color: AppColors.brandDark,
          ),
          const SizedBox(width: 8),
          const Text(
            'You are a member',
            style: TextStyle(fontSize: 13, color: AppColors.brandDark),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.brand.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              role.displayName,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.brandDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pending application banner ────────────────────────────────────────────────

class _PendingApplicationBanner extends StatelessWidget {
  const _PendingApplicationBanner({required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final isAwaiting = status == ApplicationStatus.approvedPendingStudent;
    final color = isAwaiting ? AppColors.info : AppColors.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isAwaiting
                ? Icons.mark_email_unread_outlined
                : Icons.hourglass_top_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isAwaiting
                  ? 'Awaiting your response — check My Applications'
                  : 'Application pending review',
              style: TextStyle(fontSize: 13, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Status chip ───────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ClubStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color;
    switch (status) {
      case ClubStatus.active:
        color = AppColors.success;
      case ClubStatus.pending:
        color = AppColors.warning;
      case ClubStatus.suspended:
        color = AppColors.danger;
      case ClubStatus.dissolved:
        color = AppColors.greyDark;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.value[0].toUpperCase() + status.value.substring(1),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

// ── Club Posts Tab ────────────────────────────────────────────────────────────

class _ClubPostsTab extends ConsumerWidget {
  const _ClubPostsTab({
    required this.clubId,
    required this.isMember,
    required this.isManager,
    this.profileId,
  });

  final String clubId;
  final bool isMember;
  final bool isManager;
  final String? profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(clubFeedProvider((clubId, isMember)));
    final theme = Theme.of(context);

    return postsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          'Failed to load posts',
          style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.greyDark),
        ),
      ),
      data: (posts) => RefreshIndicator(
        color: AppColors.brand,
        onRefresh: () =>
            ref.refresh(clubFeedProvider((clubId, isMember)).future),
        child: CustomScrollView(
          slivers: [
            if (isManager)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: OutlinedButton.icon(
                    onPressed: () => context.pushNamed(
                      RouteNames.createPost,
                      queryParameters: {'clubId': clubId},
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('New Post'),
                  ),
                ),
              ),
            if (posts.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.article_outlined,
                        size: 64,
                        color: AppColors.grey,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No posts yet',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => PostCard(post: posts[index]),
                  childCount: posts.length,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── DEV role sheet ────────────────────────────────────────────────────────────

class _DevRoleSheet extends ConsumerStatefulWidget {
  const _DevRoleSheet({
    required this.clubId,
    required this.profileId,
    required this.onDone,
  });

  final String clubId;
  final String profileId;
  final VoidCallback onDone;

  @override
  ConsumerState<_DevRoleSheet> createState() => _DevRoleSheetState();
}

class _DevRoleSheetState extends ConsumerState<_DevRoleSheet> {
  bool _isLoading = false;

  Future<void> _grant(MembershipRole? role) async {
    setState(() => _isLoading = true);
    try {
      if (role == null) {
        await ClubRepository.instance.debugRemoveMembership(
          clubId: widget.clubId,
          profileId: widget.profileId,
        );
      } else {
        await ClubRepository.instance.debugGrantRole(
          clubId: widget.clubId,
          profileId: widget.profileId,
          role: role,
        );
      }
      widget.onDone();
      if (mounted) {
        Navigator.pop(context);
        AppToast.showSuccess(
          context,
          role == null
              ? 'Membership removed'
              : 'Granted ${role.displayName} role',
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'DEV error: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.build, size: 16, color: AppColors.warning),
              const SizedBox(width: 6),
              Text(
                'DEV — Set Membership Role',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Visible in debug builds only',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...MembershipRole.values.map(
                  (role) => OutlinedButton(
                    onPressed: () => _grant(role),
                    child: Text(role.displayName),
                  ),
                ),
                OutlinedButton(
                  onPressed: () => _grant(null),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  child: const Text('Remove Membership'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
