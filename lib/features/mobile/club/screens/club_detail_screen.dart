library;

import 'dart:io';

import 'package:flutter/services.dart';

import 'package:cached_network_image/cached_network_image.dart';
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

part '../widgets/club_detail_sections.dart';
part '../widgets/club_detail_banners.dart';

const _kAvatarRadius = 52.0;
const _kHeroImageHeight = 200.0;
// Avatar sits below the banner image. Total height is 536px:
// top(115) + gap(20) + banner(200) + gap(16) + avatar(110) + pad(8) + tabs(62) + 5px buffer.
// Flutter adds status-bar padding to expandedHeight, so we subtract it below.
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

          // Only look up suspended or banned status when not an active member.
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

  /// Includes inactive, suspended, or banned records so we can show status banners.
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

    // Subtract the status bar height (Flutter adds it back) and the hidden part
    // of the tab switcher so the header never overflows when fading out.
    final expandedHeight =
        _kDesignHeight -
        MediaQuery.paddingOf(context).top -
        (_kSegmentHeight - segmentHeight);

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
            ),
          ],
          body: TabBarView(
            children: [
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

                          if (isMember && widget.membership != null) ...[
                            _SectionCard(
                              title: 'Membership',
                              child: Column(
                                children: [
                                  const SizedBox(height: 12),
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
}
