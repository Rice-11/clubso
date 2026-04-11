library;

import 'dart:io';

import 'package:flutter/services.dart';

import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/dev_tools_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_segmented_control.dart';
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
import '../widgets/suspension_appeal_sheet.dart';

// ── Page-level constants ──────────────────────────────────────────────────────
const _kAvatarRadius = 52.0;
const _kHeroImageHeight = 200.0;
// Avatar (radius 52) sits BELOW the image. Layout:
//   topOffset(max 115) + gap(20) + image(200) + gap(16) + avatar((52+3)*2=110) + pad(8) + segment(62) = 531 + 5 buffer = 536.
// Flutter adds MediaQuery.padding.top to expandedHeight internally, so we
// subtract it here so the background always fills exactly _kDesignHeight px.
const _kDesignHeight = 536.0;
const _kPageBg = AppColors.white;
const _kSegmentHeight = 62.0;
const _kPostsSegmentEaseDistance = 72.0;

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

          // Also check for suspended/banned status (active memberships are
          // already covered above — this catches non-active states)
          final anyMembershipAsync = profile != null && !isMember
              ? ref.watch(
                  clubMembershipAnyStatusProvider((
                    clubId: clubId,
                    profileId: profile.profileId,
                  )),
                )
              : null;
          final anyMembership = anyMembershipAsync?.asData?.value;

          return _ClubDetailBody(
            clubId: clubId,
            club: club,
            isMember: isMember,
            isManager: isManager,
            membership: membership,
            anyMembership: anyMembership,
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
                ref.invalidate(
                  clubMembershipAnyStatusProvider((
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
    this.anyMembership,
    required this.pendingApp,
    required this.profileId,
    required this.onRefresh,
  });

  final String clubId;
  final ClubModel club;
  final bool isMember;
  final bool isManager;
  final ClubMembershipModel? membership;

  /// Membership regardless of status — used to detect suspended/banned.
  final ClubMembershipModel? anyMembership;
  final ClubApplicationModel? pendingApp;
  final String? profileId;
  final VoidCallback onRefresh;

  @override
  ConsumerState<_ClubDetailBody> createState() => _ClubDetailBodyState();
}

class _ClubDetailBodyState extends ConsumerState<_ClubDetailBody> {
  bool _uploadingBanner = false;
  bool _uploadingLogo = false;
  TabController? _tabController;
  int _activeTabIndex = 0;
  double _postsScrollOffset = 0;

  void _bindTabController(TabController controller) {
    if (identical(_tabController, controller)) return;
    _tabController?.removeListener(_handleTabChanged);
    _tabController = controller;
    _activeTabIndex = controller.index;
    controller.addListener(_handleTabChanged);
  }

  void _handleTabChanged() {
    final controller = _tabController;
    if (controller == null || !mounted) return;
    final nextIndex = controller.index;
    if (nextIndex == _activeTabIndex) return;
    setState(() => _activeTabIndex = nextIndex);
  }

  void _handlePostsScrollOffset(double offset) {
    final safeOffset = offset < 0 ? 0.0 : offset;
    if ((_postsScrollOffset - safeOffset).abs() < 0.5 || !mounted) return;
    setState(() => _postsScrollOffset = safeOffset);
  }

  // ── Image upload ────────────────────────────────────────────────────────────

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
  void dispose() {
    _tabController?.removeListener(_handleTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final club = widget.club;
    final isMember = widget.isMember;
    final isManager = widget.isManager;
    final canManageClub = isManager && club.status == ClubStatus.active;
    final postsScrollT = (_postsScrollOffset / _kPostsSegmentEaseDistance)
        .clamp(0.0, 1.0);
    final postsSegmentVisibility =
        1 - Curves.easeOutCubic.transform(postsScrollT);
    final segmentVisibility = _activeTabIndex == 1
        ? postsSegmentVisibility
        : 1.0;
    final segmentHeight = _kSegmentHeight * segmentVisibility;

    // expandedHeight must subtract the status bar height so that the
    // FlexibleSpaceBar background always fills exactly _kDesignHeight total.
    // Also subtract the collapsed portion of the segment bar so the hero
    // section never overflows its bounds when the segment bar fades out.
    final expandedHeight =
        _kDesignHeight -
        MediaQuery.paddingOf(context).top -
        (_kSegmentHeight - segmentHeight);

    // Events data
    final eventsAsync = ref.watch(clubEventsProvider(widget.clubId));
    final allEvents = eventsAsync.asData?.value.toList() ?? [];
    final totalEvents = allEvents
        .where(
          (e) =>
              e.status == EventStatus.completed ||
              e.status == EventStatus.published ||
              e.status == EventStatus.delayed,
        )
        .length;
    // ── Bottom bar ────────────────────────────────────────────────────────────
    final anyMs = widget.anyMembership;
    final isSuspended = anyMs?.status == MembershipStatus.suspended;
    final isBanned = anyMs?.status == MembershipStatus.banned;

    Widget? bottomBar;
    if (canManageClub) {
      bottomBar = SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppFilledButton(
            onPressed: () => context.pushNamed(
              RouteNames.clubDashboard,
              pathParameters: {'id': widget.clubId},
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.dashboard_outlined),
                SizedBox(width: 8),
                Text('Club Dashboard'),
              ],
            ),
          ),
        ),
      );
    } else if (isManager && club.status != ClubStatus.active) {
      final restrictedMessage = switch (club.status) {
        ClubStatus.inactive => 'Club is deactivated',
        ClubStatus.suspended => 'Club is suspended',
        ClubStatus.dissolved => 'Club is dissolved',
        ClubStatus.pending => 'Club is pending approval',
        ClubStatus.active => 'Club access is restricted',
      };
      bottomBar = SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppFilledButton(
            onPressed: null,
            backgroundColor: AppColors.warning.withValues(alpha: 0.15),
            foregroundColor: AppColors.warning,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.pause_circle_outline),
                const SizedBox(width: 8),
                Text(restrictedMessage),
              ],
            ),
          ),
        ),
      );
    } else if (isBanned) {
      bottomBar = SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppFilledButton(
            onPressed: null,
            backgroundColor: AppColors.danger.withValues(alpha: 0.15),
            foregroundColor: AppColors.danger,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.block),
                SizedBox(width: 8),
                Text('You are banned from this club'),
              ],
            ),
          ),
        ),
      );
    } else if (isSuspended) {
      bottomBar = SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppFilledButton(
            onPressed: null,
            backgroundColor: AppColors.warning.withValues(alpha: 0.15),
            foregroundColor: AppColors.warning,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.pause_circle_outline),
                SizedBox(width: 8),
                Text('Membership Suspended'),
              ],
            ),
          ),
        ),
      );
    } else if (!isMember &&
        widget.pendingApp == null &&
        club.status == ClubStatus.active) {
      bottomBar = SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppFilledButton(
            onPressed: () => context.pushNamed(
              RouteNames.clubApply,
              pathParameters: {'id': widget.clubId},
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add),
                SizedBox(width: 8),
                Text('Apply to Join'),
              ],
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
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: SliverAppBar(
                backgroundColor: _kPageBg,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                expandedHeight: expandedHeight,
                pinned: true,
                titleSpacing: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => context.pop(),
                ),
                title: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    club.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                actions: [
                  if (widget.isMember)
                    IconButton(
                      icon: const Icon(Icons.group_outlined),
                      onPressed: () => context.pushNamed(
                        RouteNames.clubMembers,
                        pathParameters: {'id': widget.clubId},
                      ),
                    ),
                  if (ref.watch(devToolsEnabledProvider))
                    IconButton(
                      icon: const Icon(Icons.build_outlined, size: 20),
                      tooltip: 'DEV: Set role',
                      onPressed: () => _showDevSheet(
                        context,
                        widget.clubId,
                        widget.profileId,
                      ),
                    ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.none,
                  background: _HeroSection(
                    club: club,
                    isManager: canManageClub,
                    uploadingBanner: _uploadingBanner,
                    uploadingLogo: _uploadingLogo,
                    onEditBanner: () => _pickAndUpload(isBanner: true),
                    onEditLogo: () => _pickAndUpload(isBanner: false),
                  ),
                ),
                bottom: PreferredSize(
                  preferredSize: Size.fromHeight(segmentHeight),
                  child: SizedBox(
                    height: segmentHeight,
                    child: IgnorePointer(
                      ignoring: segmentVisibility <= 0.01,
                      child: Opacity(
                        opacity: segmentVisibility,
                        child: Transform.translate(
                          offset: Offset(0, -10 * (1 - segmentVisibility)),
                          child: Container(
                            color: _kPageBg,
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                            child: Builder(
                              builder: (context) {
                                final tabCtrl = DefaultTabController.of(
                                  context,
                                );
                                _bindTabController(tabCtrl);
                                return AnimatedBuilder(
                                  animation: tabCtrl,
                                  builder: (_, _) => AppSegmentedControl<int>(
                                    segments: const {0: 'Details', 1: 'Posts'},
                                    selectedValue:
                                        (tabCtrl.animation?.value ??
                                                tabCtrl.index.toDouble())
                                            .round(),
                                    onChanged: (i) => tabCtrl.animateTo(i),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ), // SliverOverlapAbsorber
          ],
          body: TabBarView(
            children: [
              // ── Tab 0: Details ────────────────────────────────────────
              Builder(
                builder: (BuildContext context) => CustomScrollView(
                  cacheExtent: 3000.0,
                  slivers: [
                    SliverOverlapInjector(
                      handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                        context,
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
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
                                  Container(
                                    width: 1,
                                    height: 40,
                                    color: AppColors.grey,
                                  ),
                                  Expanded(
                                    child: _StatItem(
                                      label: 'Events',
                                      value: '$totalEvents',
                                      icon: Icons.event_outlined,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 40,
                                    color: AppColors.grey,
                                  ),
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

                          // ── Suspension banner ────────────────────────────────
                          if (club.status == ClubStatus.suspended)
                            _SuspensionBanner(
                              club: club,
                              profileId: widget.profileId,
                            ),
                          if (club.status == ClubStatus.suspended)
                            const SizedBox(height: 12),
                          if (club.status == ClubStatus.inactive)
                            const _DeactivatedBanner(),
                          if (club.status == ClubStatus.inactive)
                            const SizedBox(height: 12),
                          if (club.status == ClubStatus.dissolved)
                            const _DissolvedBanner(),
                          if (club.status == ClubStatus.dissolved)
                            const SizedBox(height: 12),

                          // ── About card ─────────────────────────────────────────
                          _SectionCard(
                            title: 'About',
                            trailing: canManageClub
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

                          // ── Suspended/Banned membership banner ────────────────
                          if (isSuspended && anyMs != null) ...[
                            _MemberSuspensionBanner(
                              membership: anyMs,
                              clubId: widget.clubId,
                              profileId: widget.profileId,
                            ),
                            const SizedBox(height: 12),
                          ] else if (isBanned && anyMs != null) ...[
                            _MemberBanBanner(membership: anyMs),
                            const SizedBox(height: 12),
                          ],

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
                                          color: AppColors.brand.withValues(
                                            alpha: 0.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.badge_outlined,
                                          color: AppColors.brandDark,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            widget.membership!.role.displayName,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.brandDark,
                                                ),
                                          ),
                                          Text(
                                            'Since ${DateFormat('MMM yyyy').format(widget.membership!.joinedAt)}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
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
                                            pathParameters: {
                                              'id': widget.clubId,
                                            },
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
                                            pathParameters: {
                                              'id': widget.clubId,
                                            },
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
                                            pathParameters: {
                                              'id': widget.clubId,
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!widget
                                      .membership!
                                      .role
                                      .isLeadership) ...[
                                    const SizedBox(height: 6),
                                    SizedBox(
                                      width: double.infinity,
                                      child: TextButton.icon(
                                        onPressed: () =>
                                            _confirmLeaveClub(context, ref),
                                        icon: const Icon(
                                          Icons.exit_to_app,
                                          size: 18,
                                        ),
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
                        ]),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Tab 1: Posts ──────────────────────────────────────────
              Builder(
                builder: (BuildContext context) => _ClubPostsTab(
                  outerContext: context,
                  clubId: widget.clubId,
                  isMember: isMember,
                  isManager: isManager,
                  clubStatus: club.status,
                  profileId: widget.profileId,
                  onScrollOffsetChanged: _handlePostsScrollOffset,
                ),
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
// Hero section — contained banner image + identity row below toolbar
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
    final topOffset = MediaQuery.paddingOf(context).top + kToolbarHeight;
    const avatarPad = 3.0;

    return Container(
      color: _kPageBg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Space for status bar + toolbar + gap above image
            SizedBox(height: topOffset + 20),

            // ── Banner image ─────────────────────────────────────────
            SizedBox(
              height: _kHeroImageHeight,
              child: Stack(
                children: [
                  GestureDetector(
                    onLongPress: isManager && !uploadingBanner
                        ? () {
                            HapticFeedback.mediumImpact();
                            onEditBanner();
                          }
                        : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: SizedBox.expand(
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
                                    colors: [
                                      Color(0xFF5E8E73),
                                      AppColors.brandDark,
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (isManager)
                    Positioned(
                      top: 10,
                      right: 10,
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
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Identity row — avatar left, name+slogan right ─────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(avatarPad),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _kPageBg,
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
                                  fontSize: 24,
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
                const SizedBox(width: 16),
                // Name + slogan
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        club.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                          letterSpacing: -0.5,
                          height: 1.15,
                        ),
                      ),
                      if (club.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          club.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
    this.titleColor,
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey),
        boxShadow: const [
          BoxShadow(
            color: Color(0x07000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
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
                  color: titleColor ?? AppColors.black,
                  letterSpacing: -0.2,
                ),
              ),
              if (trailing != null) ...[const Spacer(), trailing!],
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
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.brandDark),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.black,
            letterSpacing: -0.3,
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
                borderRadius: BorderRadius.circular(14),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 15,
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppFilledButton(
            onPressed: _saving ? null : _save,
            inline: true,
            child: const Text('Save'),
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
      case ClubStatus.inactive:
        color = AppColors.warning;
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
// Deactivated banner
// ─────────────────────────────────────────────────────────────────────────────

class _DeactivatedBanner extends StatelessWidget {
  const _DeactivatedBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pause_circle_outline,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Club Deactivated',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'This club has been deactivated by admin. Club activities are suspended, including new posts and applications.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dissolved banner
// ─────────────────────────────────────────────────────────────────────────────

class _DissolvedBanner extends StatelessWidget {
  const _DissolvedBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.gpp_bad_outlined,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Club Dissolved',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'This club has been dissolved. Club activities are permanently disabled.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Suspension banner with appeal option
// ─────────────────────────────────────────────────────────────────────────────

class _SuspensionBanner extends ConsumerWidget {
  const _SuspensionBanner({required this.club, required this.profileId});

  final ClubModel club;
  final String? profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Check if the user already has a pending appeal
    final hasPendingAppeal = profileId != null
        ? ref
              .watch(
                pendingAppealProvider((clubId: club.id, profileId: profileId!)),
              )
              .asData
              ?.value
        : null;
    final alreadyAppealed = hasPendingAppeal != null;

    // Format suspension period
    String periodText;
    if (club.suspendedUntil != null) {
      final remaining = club.suspendedUntil!.difference(DateTime.now());
      if (remaining.isNegative) {
        periodText = 'Suspension period has ended — pending review.';
      } else if (remaining.inDays > 0) {
        periodText =
            'Suspended for ${remaining.inDays} more day${remaining.inDays == 1 ? '' : 's'}.';
      } else {
        periodText =
            'Suspended for ${remaining.inHours} more hour${remaining.inHours == 1 ? '' : 's'}.';
      }
    } else {
      periodText = 'Suspended indefinitely.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.block, color: AppColors.danger, size: 20),
              const SizedBox(width: 8),
              Text(
                'Club Suspended',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            periodText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (club.suspensionReason != null &&
              club.suspensionReason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Reason: ${club.suspensionReason}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (profileId != null) ...[
            if (alreadyAppealed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.hourglass_top,
                      size: 16,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your appeal is under review',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.info,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => SuspensionAppealSheet.show(context, club.id),
                  icon: const Icon(Icons.gavel, size: 16),
                  label: const Text('Submit an Appeal'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Club Posts Tab
// ─────────────────────────────────────────────────────────────────────────────

class _ClubPostsTab extends ConsumerWidget {
  const _ClubPostsTab({
    required this.outerContext,
    required this.clubId,
    required this.isMember,
    required this.isManager,
    required this.clubStatus,
    required this.onScrollOffsetChanged,
    this.profileId,
  });

  final BuildContext outerContext;
  final String clubId;
  final bool isMember;
  final bool isManager;
  final ClubStatus clubStatus;
  final ValueChanged<double> onScrollOffsetChanged;
  final String? profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(clubFeedProvider((clubId, isMember)));
    final theme = Theme.of(context);
    final canCreatePosts = isManager && clubStatus == ClubStatus.active;

    final handle = NestedScrollView.sliverOverlapAbsorberHandleFor(
      outerContext,
    );
    Widget withScrollListener(Widget child) {
      return NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis != Axis.vertical) {
            return false;
          }
          onScrollOffsetChanged(notification.metrics.pixels);
          return false;
        },
        child: child,
      );
    }

    return postsAsync.when(
      loading: () => withScrollListener(
        CustomScrollView(
          slivers: [
            SliverOverlapInjector(handle: handle),
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            ),
          ],
        ),
      ),
      error: (e, _) => withScrollListener(
        CustomScrollView(
          slivers: [
            SliverOverlapInjector(handle: handle),
            SliverFillRemaining(
              child: Center(
                child: Text(
                  'Failed to load posts',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      data: (posts) => withScrollListener(
        RefreshIndicator(
          color: AppColors.brand,
          onRefresh: () =>
              ref.refresh(clubFeedProvider((clubId, isMember)).future),
          child: CustomScrollView(
            cacheExtent: 3000.0,
            slivers: [
              SliverOverlapInjector(handle: handle),
              if (canCreatePosts)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => context.pushNamed(
                          RouteNames.createPost,
                          queryParameters: {'clubId': clubId},
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.brand,
                          side: const BorderSide(color: AppColors.brand),
                          textStyle: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('New Post'),
                      ),
                    ),
                  ),
                ),
              if (isManager && clubStatus != ClubStatus.active)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        'Posting is unavailable while this club is ${clubStatus.value}.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
                      canPin: canCreatePosts,
                      onPinToggle: canCreatePosts
                          ? (pin) async {
                              await SocialRepository.instance.togglePinPost(
                                postId: posts[index].id,
                                pin: pin,
                              );
                              ref.invalidate(
                                clubFeedProvider((clubId, isMember)),
                              );
                            }
                          : null,
                    ),
                    childCount: posts.length,
                  ),
                ),
            ],
          ),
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

// ── Member suspension banner ─────────────────────────────────────────────────

class _MemberSuspensionBanner extends ConsumerWidget {
  const _MemberSuspensionBanner({
    required this.membership,
    required this.clubId,
    this.profileId,
  });

  final ClubMembershipModel membership;
  final String clubId;
  final String? profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final untilStr = membership.suspendedUntil != null
        ? DateFormat('d MMM yyyy').format(membership.suspendedUntil!.toLocal())
        : 'indefinitely';

    // Check if user already has a pending appeal
    final appealAsync = profileId != null
        ? ref.watch(
            pendingAppealProvider((clubId: clubId, profileId: profileId!)),
          )
        : null;
    final hasAppeal = appealAsync?.asData?.value != null;

    return _SectionCard(
      title: 'Membership Suspended',
      titleColor: AppColors.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.pause_circle_outline,
                color: AppColors.warning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Suspended until $untilStr',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          if (membership.suspensionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Reason: ${membership.suspensionReason}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (hasAppeal)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.info,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your appeal is being reviewed',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.info,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (profileId != null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  builder: (_) => SuspensionAppealSheet(clubId: clubId),
                ),
                icon: const Icon(Icons.gavel_outlined),
                label: const Text('Submit Appeal'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Member ban banner ────────────────────────────────────────────────────────

class _MemberBanBanner extends StatelessWidget {
  const _MemberBanBanner({required this.membership});

  final ClubMembershipModel membership;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _SectionCard(
      title: 'Banned from Club',
      titleColor: AppColors.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.block, color: AppColors.danger, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'You have been permanently banned from this club.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
          if (membership.banReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Reason: ${membership.banReason}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
