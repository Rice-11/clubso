library;

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/dev_tools_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../edge/tflite_moderator/moderator.dart';
import '../models/club_application_model.dart';
import '../models/club_membership_model.dart';
import '../models/club_model.dart';
import '../providers/providers.dart';
import '../repositories/club_repository.dart';
import '../../event/models/event_model.dart';
import '../../event/providers/providers.dart';
import '../../profile/providers/profile_provider.dart';
import '../../social/providers/social_providers.dart';
import '../../social/repositories/social_repository.dart';
import '../../social/widgets/post_card.dart';

// ── Page-level constants ──────────────────────────────────────────────────────
const _kBannerHeight = 200.0;
const _kAvatarRadius = 40.0;
// Total design height = banner(200) + identity(68) + tabbar(48) = 316.
// Flutter adds MediaQuery.padding.top to expandedHeight internally, so we
// subtract it here so the background always fills exactly 316px total.
const _kDesignHeight = 316.0;
const _kPageBg = Color(0xFFF5F5F7);
const _kCardBg = Color(0xFFE8EAED);

class ClubDetailScreen extends ConsumerWidget {
  const ClubDetailScreen({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(clubDetailProvider(clubId));
    final profile = ref.watch(profileProvider).profile;

    return Scaffold(
      backgroundColor: _kPageBg,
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
// Body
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

  // ── Image upload ────────────────────────────────────────────────────────────

  Future<void> _pickAndUpload({required bool isBanner}) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (isBanner) _uploadingBanner = true;
      else _uploadingLogo = true;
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
        AppToast.showSuccess(context, isBanner ? 'Banner updated' : 'Logo updated');
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() { _uploadingBanner = false; _uploadingLogo = false; });
      }
    }
  }

  // ── Edit description ────────────────────────────────────────────────────────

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

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final club = widget.club;
    final isMember = widget.isMember;
    final isManager = widget.isManager;

    // expandedHeight must subtract the status bar height so that the
    // FlexibleSpaceBar background always fills exactly _kDesignHeight total.
    final expandedHeight =
        _kDesignHeight - MediaQuery.paddingOf(context).top;

    // Events data
    final eventsAsync = ref.watch(clubEventsProvider(widget.clubId));
    final allEvents = eventsAsync.asData?.value?.toList() ?? [];
    final totalEvents = allEvents
        .where(
          (e) =>
              e.status == EventStatus.completed ||
              e.status == EventStatus.published ||
              e.status == EventStatus.delayed,
        )
        .length;
    final now = DateTime.now();
    allEvents.sort((a, b) => a.startTime.compareTo(b.startTime));
    final upcomingEvents = allEvents
        .where(
          (e) =>
              e.status == EventStatus.published && e.startTime.isAfter(now),
        )
        .take(3)
        .toList();

    // ── Bottom bar ────────────────────────────────────────────────────────────
    Widget? bottomBar;
    if (isManager) {
      bottomBar = SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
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
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ),
      );
    } else if (!isMember &&
        widget.pendingApp == null &&
        club.status == ClubStatus.active) {
      bottomBar = SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: FilledButton.icon(
            onPressed: () => context.pushNamed(
              RouteNames.clubApply,
              pathParameters: {'id': widget.clubId},
            ),
            icon: const Icon(Icons.add),
            label: const Text('Apply to Join'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _kPageBg,
      bottomNavigationBar: bottomBar,
      body: DefaultTabController(
        length: 2,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              backgroundColor: _kPageBg,
              expandedHeight: expandedHeight,
              pinned: true,
              forceElevated: innerBoxIsScrolled,
              title: Text(
                club.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.none,
                background: _HeroSection(
                  club: club,
                  isManager: widget.isManager,
                  uploadingBanner: _uploadingBanner,
                  uploadingLogo: _uploadingLogo,
                  onEditBanner: () => _pickAndUpload(isBanner: true),
                  onEditLogo: () => _pickAndUpload(isBanner: false),
                ),
              ),
              actions: [
                if (ref.watch(devToolsEnabledProvider))
                  IconButton(
                    icon: const Icon(Icons.build_outlined),
                    tooltip: 'DEV: Set role',
                    onPressed: () =>
                        _showDevSheet(context, widget.clubId, widget.profileId),
                  ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Container(
                  color: _kPageBg,
                  child: const TabBar(
                    tabs: [Tab(text: 'Details'), Tab(text: 'Posts')],
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              // ── Tab 0: Details ────────────────────────────────────────
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  // ── Club Details card (stats) ──────────────────────────
                  _SectionCard(
                    title: 'Club Details',
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _StatItem(
                              label: 'Members',
                              value: '${club.memberCount}',
                              icon: Icons.people_outline,
                            ),
                          ),
                          Container(width: 1, height: 40, color: AppColors.grey),
                          Expanded(
                            child: _StatItem(
                              label: 'Events',
                              value: '$totalEvents',
                              icon: Icons.event_outlined,
                            ),
                          ),
                          Container(width: 1, height: 40, color: AppColors.grey),
                          Expanded(
                            child: _StatItem(
                              label: 'Since',
                              value: '${club.createdAt.year}',
                              icon: Icons.calendar_today_outlined,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── About card ─────────────────────────────────────────
                  _SectionCard(
                    title: 'About',
                    trailing: isManager
                        ? GestureDetector(
                            onTap: _editDescription,
                            child: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppColors.greyDark,
                            ),
                          )
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        club.description.isEmpty
                            ? 'No description provided yet.'
                            : club.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: club.description.isEmpty
                              ? AppColors.greyDark
                              : null,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Current events card ────────────────────────────────
                  _SectionCard(
                    title: 'Current Events',
                    trailing: GestureDetector(
                      onTap: () => context.pushNamed(
                        RouteNames.clubEvents,
                        pathParameters: {'id': widget.clubId},
                      ),
                      child: Text(
                        'See all',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.brandDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    child: upcomingEvents.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              'No upcoming events at the moment.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.greyDark,
                              ),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Column(
                              children: upcomingEvents
                                  .map((e) => _UpcomingEventTile(event: e))
                                  .toList(),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),

                  // ── Membership section ─────────────────────────────────
                  if (isMember && widget.membership != null) ...[
                    _SectionCard(
                      title: 'Membership',
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          // Role row
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.brand.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.badge_outlined,
                                  color: AppColors.brandDark,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.membership!.role.displayName,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.brandDark,
                                    ),
                                  ),
                                  Text(
                                    'Since ${DateFormat('MMM yyyy').format(widget.membership!.joinedAt)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.greyDark,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              const Icon(
                                Icons.check_circle_outline,
                                size: 18,
                                color: AppColors.brandDark,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          // Quick links
                          Row(
                            children: [
                              Expanded(
                                child: _QuickLinkTile(
                                  icon: Icons.people_outlined,
                                  label: 'Members',
                                  onTap: () => context.pushNamed(
                                    RouteNames.clubMembers,
                                    pathParameters: {'id': widget.clubId},
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuickLinkTile(
                                  icon: Icons.event_outlined,
                                  label: 'Events',
                                  onTap: () => context.pushNamed(
                                    RouteNames.clubEvents,
                                    pathParameters: {'id': widget.clubId},
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuickLinkTile(
                                  icon: Icons.folder_outlined,
                                  label: 'Documents',
                                  onTap: () => context.pushNamed(
                                    RouteNames.clubDocuments,
                                    pathParameters: {'id': widget.clubId},
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (!widget.membership!.role.isLeadership) ...[
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: () =>
                                    _confirmLeaveClub(context, ref),
                                icon: const Icon(Icons.exit_to_app, size: 18),
                                label: const Text('Leave Club'),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ] else if (widget.pendingApp != null)
                    _PendingApplicationBanner(
                      status: widget.pendingApp!.effectiveStatus,
                    ),
                ],
              ),

              // ── Tab 1: Posts ──────────────────────────────────────────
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
// Hero section — banner + overlapping avatar + name/category
// ─────────────────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.club,
    required this.isManager,
    required this.uploadingBanner,
    required this.uploadingLogo,
    required this.onEditBanner,
    required this.onEditLogo,
  });

  final ClubModel club;
  final bool isManager;
  final bool uploadingBanner;
  final bool uploadingLogo;
  final VoidCallback onEditBanner;
  final VoidCallback onEditLogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        // ── Page background (identity area below banner) ───────────────
        Positioned.fill(child: Container(color: _kPageBg)),

        // ── Banner image ───────────────────────────────────────────────
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _kBannerHeight,
          child: club.bannerUrl != null
              ? CachedNetworkImage(
                  imageUrl: club.bannerUrl!,
                  fit: BoxFit.cover,
                )
              : Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF5E8E73), AppColors.brandDark],
                    ),
                  ),
                ),
        ),

        // ── Edit banner button (manager) ───────────────────────────────
        if (isManager)
          Positioned(
            top: 80,
            right: 12,
            child: GestureDetector(
              onTap: uploadingBanner ? null : onEditBanner,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: uploadingBanner
                    ? const SizedBox(
                        width: 14,
                        height: 14,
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
                            size: 13,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),

        // ── Avatar (overlapping banner/identity boundary) ──────────────
        Positioned(
          top: _kBannerHeight - _kAvatarRadius,
          left: 16,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _kPageBg, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: _kAvatarRadius,
                  backgroundColor: AppColors.brandLight,
                  backgroundImage: club.logoUrl != null
                      ? CachedNetworkImageProvider(club.logoUrl!)
                      : null,
                  child: club.logoUrl == null
                      ? Text(
                          club.name[0],
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: AppColors.brand,
                          ),
                        )
                      : null,
                ),
              ),
              if (isManager)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: uploadingLogo ? null : onEditLogo,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: AppColors.brandDark,
                        shape: BoxShape.circle,
                        border: Border.all(color: _kPageBg, width: 2),
                      ),
                      child: uploadingLogo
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
        ),

        // ── Club name + category (right of avatar, in identity area) ───
        Positioned(
          top: _kBannerHeight + 8,
          left: 16 + _kAvatarRadius * 2 + 14,
          right: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                club.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    club.category,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StatusChip(status: club.status),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section card — grey-filled card with title label
// ─────────────────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.black,
                ),
              ),
              if (trailing != null) ...[
                const Spacer(),
                trailing!,
              ],
            ],
          ),
          child,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat item
// ─────────────────────────────────────────────────────────────────────────────

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: valueColor ?? AppColors.greyDark),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.black,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick link tile
// ─────────────────────────────────────────────────────────────────────────────

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.brandDark),
            const SizedBox(height: 5),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Upcoming event tile
// ─────────────────────────────────────────────────────────────────────────────

class _UpcomingEventTile extends StatelessWidget {
  const _UpcomingEventTile({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isVolunteer = event.eventType == EventType.volunteer;
    final dateStr = DateFormat('d MMM').format(event.startTime.toLocal());
    final timeStr = DateFormat('HH:mm').format(event.startTime.toLocal());

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => context.pushNamed(
          RouteNames.eventDetail,
          pathParameters: {'id': event.id},
        ),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              // Date block
              Container(
                width: 42,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.brandLight.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      DateFormat('MMM').format(event.startTime.toLocal()).toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.brandDark,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat('d').format(event.startTime.toLocal()),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.black,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 11,
                          color: AppColors.greyDark,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$dateStr · $timeStr',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                        if (isVolunteer) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.info.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Volunteer',
                              style: TextStyle(
                                fontSize: 9,
                                color: AppColors.info,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: AppColors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Edit description sheet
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
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Pending application banner
// ─────────────────────────────────────────────────────────────────────────────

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

// ─────────────────────────────────────────────────────────────────────────────
// Status chip
// ─────────────────────────────────────────────────────────────────────────────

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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.value[0].toUpperCase() + status.value.substring(1),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Club Posts Tab
// ─────────────────────────────────────────────────────────────────────────────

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
                  (context, index) => PostCard(
                    post: posts[index],
                    canPin: isManager,
                    onPinToggle: isManager
                        ? (pin) async {
                            await SocialRepository.instance.togglePinPost(
                              postId: posts[index].id,
                              pin: pin,
                            );
                            ref.invalidate(clubFeedProvider((clubId, isMember)));
                          }
                        : null,
                  ),
                  childCount: posts.length,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEV role sheet
// ─────────────────────────────────────────────────────────────────────────────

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
