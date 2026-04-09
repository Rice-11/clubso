library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_segmented_control.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/club_application_model.dart';
import '../providers/providers.dart';
import '../repositories/club_repository.dart';
import '../../profile/providers/profile_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Main screen — Active | Accepted | Rejected
// ─────────────────────────────────────────────────────────────────────────────

enum _Segment { active, accepted, rejected }

class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({super.key});

  @override
  ConsumerState<MyApplicationsScreen> createState() =>
      _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  _Segment _segment = _Segment.active;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _Segment.values.indexOf(_segment));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<ClubApplicationModel> _filtered(List<ClubApplicationModel> apps, _Segment seg) =>
      switch (seg) {
        _Segment.active => apps
            .where((a) =>
                a.effectiveStatus == ApplicationStatus.pending ||
                a.effectiveStatus == ApplicationStatus.approvedPendingStudent)
            .toList(),
        _Segment.accepted => apps
            .where((a) => a.effectiveStatus == ApplicationStatus.accepted)
            .toList(),
        _Segment.rejected => apps
            .where((a) => a.effectiveStatus == ApplicationStatus.rejectedByLeader)
            .toList(),
      };

  (String label, IconData icon) _emptyFor(_Segment seg) => switch (seg) {
        _Segment.active => ('No active applications', Icons.inbox_outlined),
        _Segment.accepted => (
            'No accepted applications',
            Icons.check_circle_outline_rounded
          ),
        _Segment.rejected => ('No rejections', Icons.do_not_disturb_outlined),
      };

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Applications')),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
      );
    }

    final appsAsync = ref.watch(myApplicationsProvider(profile.profileId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Applications'),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    _ApplicationHistoryScreen(profileId: profile.profileId),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: AppSegmentedControl<_Segment>(
              segments: const {
                _Segment.active: 'Active',
                _Segment.accepted: 'Accepted',
                _Segment.rejected: 'Rejected',
              },
              selectedValue: _segment,
              onChanged: (v) {
                setState(() => _segment = v);
                _pageController.animateToPage(
                  _Segment.values.indexOf(v),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ),
          Expanded(
            child: appsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Failed to load applications',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              data: (apps) => PageView(
                controller: _pageController,
                onPageChanged: (index) =>
                    setState(() => _segment = _Segment.values[index]),
                children: _Segment.values.map((seg) {
                  final filtered = _filtered(apps, seg);
                  if (filtered.isEmpty) {
                    final (label, icon) = _emptyFor(seg);
                    return _EmptyState(label: label, icon: icon);
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _ApplicationCard(
                      app: filtered[i],
                      profileId: profile.profileId,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// History screen — Accepted | Cancelled (push page)
// ─────────────────────────────────────────────────────────────────────────────

enum _HistSegment { accepted, cancelled }

class _ApplicationHistoryScreen extends ConsumerStatefulWidget {
  const _ApplicationHistoryScreen({required this.profileId});

  final String profileId;

  @override
  ConsumerState<_ApplicationHistoryScreen> createState() =>
      _ApplicationHistoryScreenState();
}

class _ApplicationHistoryScreenState
    extends ConsumerState<_ApplicationHistoryScreen> {
  _HistSegment _segment = _HistSegment.accepted;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _HistSegment.values.indexOf(_segment));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<ClubApplicationModel> _filtered(List<ClubApplicationModel> apps, _HistSegment seg) =>
      switch (seg) {
        _HistSegment.accepted => apps
            .where((a) => a.effectiveStatus == ApplicationStatus.accepted)
            .toList(),
        _HistSegment.cancelled => apps
            .where((a) =>
                a.effectiveStatus == ApplicationStatus.rejectedByStudent ||
                a.effectiveStatus == ApplicationStatus.expired)
            .toList(),
      };

  (String label, IconData icon) _emptyFor(_HistSegment seg) => switch (seg) {
        _HistSegment.accepted => (
            'No accepted applications',
            Icons.check_circle_outline_rounded
          ),
        _HistSegment.cancelled => ('No cancelled applications', Icons.undo_rounded),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appsAsync = ref.watch(myApplicationsProvider(widget.profileId));

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: AppSegmentedControl<_HistSegment>(
              segments: const {
                _HistSegment.accepted: 'Accepted',
                _HistSegment.cancelled: 'Cancelled',
              },
              selectedValue: _segment,
              onChanged: (v) {
                setState(() => _segment = v);
                _pageController.animateToPage(
                  _HistSegment.values.indexOf(v),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ),
          Expanded(
            child: appsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Failed to load history',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              data: (apps) => PageView(
                controller: _pageController,
                onPageChanged: (index) =>
                    setState(() => _segment = _HistSegment.values[index]),
                children: _HistSegment.values.map((seg) {
                  final filtered = _filtered(apps, seg);
                  if (filtered.isEmpty) {
                    final (label, icon) = _emptyFor(seg);
                    return _EmptyState(label: label, icon: icon);
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _ApplicationCard(
                      app: filtered[i],
                      profileId: widget.profileId,
                      allowReapply: seg == _HistSegment.cancelled,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Application card
// ─────────────────────────────────────────────────────────────────────────────

class _ApplicationCard extends ConsumerStatefulWidget {
  const _ApplicationCard({
    required this.app,
    required this.profileId,
    this.allowReapply = false,
  });

  final ClubApplicationModel app;
  final String profileId;

  /// When true, expired/cancelled cards show a Re-apply button instead of
  /// the usual action set.  Used on the history Cancelled tab.
  final bool allowReapply;

  @override
  ConsumerState<_ApplicationCard> createState() => _ApplicationCardState();
}

class _ApplicationCardState extends ConsumerState<_ApplicationCard> {
  bool _isLoading = false;

  void _refresh() => ref.invalidate(myApplicationsProvider(widget.profileId));

  Future<void> _accept() async {
    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.acceptApplication(widget.app.id);
      _refresh();
      if (mounted) AppToast.showSuccess(context, 'Welcome to the club!');
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to accept: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _decline() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline Invitation'),
        content: const Text(
          'Decline this membership offer? You can re-apply later.',
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => ctx.pop(false),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppFilledButton(
                  onPressed: () => ctx.pop(true),
                  backgroundColor: AppColors.danger,
                  inline: true,
                  child: const Text('Decline'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.declineApplication(widget.app.id);
      _refresh();
      if (mounted) AppToast.showInfo(context, 'Invitation declined');
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to decline: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Application'),
        content: Text(
          'Cancel your application to ${widget.app.clubName ?? "this club"}?',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Keep'),
          ),
          AppFilledButton(
            onPressed: () => ctx.pop(true),
            backgroundColor: AppColors.danger,
            inline: true,
            child: const Text('Cancel Application'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.cancelApplication(widget.app.id);
      _refresh();
      if (mounted) AppToast.showInfo(context, 'Application cancelled');
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to cancel: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  void _viewReason() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejection Reason'),
        content: Text(
          widget.app.rejectionReason?.isNotEmpty == true
              ? widget.app.rejectionReason!
              : 'No reason provided.',
        ),
        actions: [
          TextButton(onPressed: () => ctx.pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = widget.app.effectiveStatus;
    final color = _statusColor(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Club name + status badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.app.clubName ?? 'Club',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status.displayLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Applied ${DateFormat('d MMM yyyy').format(widget.app.appliedAt)}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.greyDark),
            ),
            if (widget.app.reason.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                widget.app.reason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],

            // ── Actions ────────────────────────────────────────────────────
            if (!_isLoading) ...[
              // History cancelled tab — re-apply on both expired & declined
              if (widget.allowReapply &&
                  (status == ApplicationStatus.expired ||
                      status == ApplicationStatus.rejectedByStudent)) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => context.pushNamed(
                      RouteNames.clubApply,
                      pathParameters: {'id': widget.app.clubId},
                    ),
                    child: const Text('Re-apply'),
                  ),
                ),
              ]
              // Main screen actions
              else if (status == ApplicationStatus.approvedPendingStudent) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _decline,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                        ),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppFilledButton(
                        onPressed: _accept,
                        inline: true,
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ] else if (status == ApplicationStatus.pending) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _cancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                    ),
                    child: const Text('Cancel Application'),
                  ),
                ),
              ] else if (status == ApplicationStatus.rejectedByLeader) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _viewReason,
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('View Reason'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.greyDark,
                  ),
                ),
              ],
            ] else ...[
              const SizedBox(height: 12),
              const Center(
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.brand,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _statusColor(ApplicationStatus status) => switch (status) {
        ApplicationStatus.pending => AppColors.warning,
        ApplicationStatus.approvedPendingStudent => AppColors.info,
        ApplicationStatus.accepted => AppColors.success,
        ApplicationStatus.rejectedByLeader => AppColors.danger,
        ApplicationStatus.rejectedByStudent => AppColors.greyDark,
        ApplicationStatus.expired => AppColors.greyDark,
      };
}
