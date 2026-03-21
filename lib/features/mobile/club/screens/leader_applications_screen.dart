library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/club_application_model.dart';
import '../providers/providers.dart';

// ─── Label helpers ─────────────────────────────────────────────────────────

String _commitmentLabel(String? v) => switch (v) {
  'casual' => 'Casual · 1–2 hrs/wk',
  'moderate' => 'Moderate · 3–5 hrs/wk',
  'dedicated' => 'Dedicated · 5+ hrs/wk',
  _ => 'Not specified',
};

IconData _commitmentIcon(String? v) => switch (v) {
  'casual' => Icons.coffee_rounded,
  'moderate' => Icons.directions_walk_rounded,
  'dedicated' => Icons.local_fire_department_rounded,
  _ => Icons.schedule_rounded,
};

String _roleLabel(String? v) => switch (v) {
  'member' => 'General Member',
  'committee' => 'Committee Member',
  'secretary' => 'Secretary',
  'treasurer' => 'Treasurer',
  'vice_president' => 'Vice President',
  'president' => 'President',
  _ => 'No preference',
};

String _expiryLabel(DateTime expiresAt) {
  final days = expiresAt.difference(DateTime.now()).inDays;
  if (days < 0) return 'Expired';
  if (days == 0) return 'Expires today';
  if (days == 1) return 'Expires tomorrow';
  return 'Expires in $days days';
}

Color _expiryColor(DateTime expiresAt) {
  final days = expiresAt.difference(DateTime.now()).inDays;
  if (days < 0) return AppColors.danger;
  if (days <= 2) return AppColors.warning;
  return AppColors.greyDark;
}

// ─── Main screen ───────────────────────────────────────────────────────────

class LeaderApplicationsScreen extends ConsumerStatefulWidget {
  const LeaderApplicationsScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<LeaderApplicationsScreen> createState() =>
      _LeaderApplicationsScreenState();
}

class _LeaderApplicationsScreenState
    extends ConsumerState<LeaderApplicationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(leaderApplicationsProvider.notifier).load(widget.clubId);
    });
  }

  void _openDetail(ClubApplicationModel app) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ApplicationDetailSheet(app: app),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(leaderApplicationsProvider);
    final theme = Theme.of(context);

    if (state.isLoading && state.applications.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          state.applications.isEmpty
              ? 'Applications'
              : 'Applications (${state.applications.length})',
        ),
      ),
      body: state.errorMessage != null && state.applications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      state.errorMessage!,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: AppColors.greyDark),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref
                        .read(leaderApplicationsProvider.notifier)
                        .load(widget.clubId),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : state.applications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.inbox_outlined,
                    size: 64,
                    color: AppColors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No pending applications',
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: AppColors.greyDark),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'New applications will appear here',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.grey),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => ref
                  .read(leaderApplicationsProvider.notifier)
                  .load(widget.clubId),
              color: AppColors.brand,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: state.applications.length,
                itemBuilder: (_, i) {
                  final app = state.applications[i];
                  return _ApplicationSummaryCard(
                    app: app,
                    onTap: () => _openDetail(app),
                  );
                },
              ),
            ),
    );
  }
}

// ─── Summary card (list item) ──────────────────────────────────────────────

class _ApplicationSummaryCard extends StatelessWidget {
  const _ApplicationSummaryCard({required this.app, required this.onTap});

  final ClubApplicationModel app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.brandLight,
                    backgroundImage: app.applicantAvatarUrl != null
                        ? CachedNetworkImageProvider(app.applicantAvatarUrl!)
                        : null,
                    child: app.applicantAvatarUrl == null
                        ? Text(
                            (app.applicantName?.isNotEmpty == true)
                                ? app.applicantName![0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.brand,
                              fontSize: 16,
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
                          app.applicantName ?? 'Applicant',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          [
                            if (app.applicantProgramme != null)
                              app.applicantProgramme!,
                            if (app.applicantYearOfStudy != null)
                              'Year ${app.applicantYearOfStudy}',
                          ].join(' · ').isNotEmpty
                              ? [
                                  if (app.applicantProgramme != null)
                                    app.applicantProgramme!,
                                  if (app.applicantYearOfStudy != null)
                                    'Year ${app.applicantYearOfStudy}',
                                ].join(' · ')
                              : 'Applied ${DateFormat('d MMM yyyy').format(app.appliedAt)}',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: AppColors.greyDark),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _expiryColor(app.expiresAt).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _expiryLabel(app.expiresAt),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _expiryColor(app.expiresAt),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.grey,
                    size: 20,
                  ),
                ],
              ),
              if (app.reason.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  app.reason,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.white.withValues(alpha: 0.7)
                        : AppColors.black.withValues(alpha: 0.6),
                    height: 1.45,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (app.commitmentLevel != null)
                    _MiniChip(
                      icon: _commitmentIcon(app.commitmentLevel),
                      label: app.commitmentLevel == 'casual'
                          ? 'Casual'
                          : app.commitmentLevel == 'moderate'
                          ? 'Moderate'
                          : 'Dedicated',
                      color: AppColors.brand,
                    ),
                  if (app.desiredRole != null && app.desiredRole != 'member')
                    _MiniChip(
                      icon: Icons.flag_outlined,
                      label: _roleLabel(app.desiredRole),
                      color: AppColors.info,
                    ),
                  if (app.skillTags.isNotEmpty)
                    _MiniChip(
                      icon: Icons.label_outline_rounded,
                      label:
                          '${app.skillTags.length} skill${app.skillTags.length == 1 ? '' : 's'}',
                      color: AppColors.greyDark,
                    ),
                  if (app.portfolioUrl != null)
                    _MiniChip(
                      icon: Icons.link_rounded,
                      label: 'Portfolio',
                      color: AppColors.greyDark,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Detail sheet ──────────────────────────────────────────────────────────
//
// Layout: Column(mainAxisSize.min) so height = handle + content + footer.
// Content is wrapped in ConstrainedBox(maxHeight 75%) + SingleChildScrollView
// so it never goes taller than 75% of the screen. Footer sits directly below
// the content — no dead space.

class _ApplicationDetailSheet extends ConsumerStatefulWidget {
  const _ApplicationDetailSheet({required this.app});

  final ClubApplicationModel app;

  @override
  ConsumerState<_ApplicationDetailSheet> createState() =>
      _ApplicationDetailSheetState();
}

class _ApplicationDetailSheetState
    extends ConsumerState<_ApplicationDetailSheet> {
  bool _isLoading = false;

  Future<void> _handleApprove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Application'),
        content: Text(
          'Approve ${widget.app.applicantName ?? "this applicant"}\'s application?\n\n'
          'They will be notified and have 7 days to accept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    final ok = await ref
        .read(leaderApplicationsProvider.notifier)
        .approve(widget.app.id);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (ok) {
      AppToast.showSuccess(
        context,
        '${widget.app.applicantName ?? "Applicant"} has been approved!',
      );
      Navigator.of(context).pop();
    } else {
      AppToast.showError(
        context,
        ref.read(leaderApplicationsProvider).errorMessage ??
            'Failed to approve. Try again.',
      );
    }
  }

  Future<void> _handleReject() async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Provide a reason for '
              '${widget.app.applicantName ?? "the applicant"}. '
              'They will see this.',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "e.g. We've reached our member capacity…",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              Navigator.of(ctx).pop(text);
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;

    setState(() => _isLoading = true);
    final ok = await ref
        .read(leaderApplicationsProvider.notifier)
        .reject(widget.app.id, reason: reason);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (ok) {
      AppToast.showInfo(
        context,
        '${widget.app.applicantName ?? "Application"} rejected.',
      );
      Navigator.of(context).pop();
    } else {
      AppToast.showError(
        context,
        ref.read(leaderApplicationsProvider).errorMessage ??
            'Failed to reject. Try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final app = widget.app;

    final hasSkillsOrInterests =
        app.skillTags.isNotEmpty || app.applicantInterests.isNotEmpty;

    // Button row height + padding so scroll content gets bottom clearance.
    const double _overlayHeight = 152.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Drag handle ─────────────────────────────────────
        const SizedBox(height: 20),
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.grey.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),

        // ── Scroll + gradient/buttons in a Stack ─────────────
        // The Stack sizes to the scroll content (non-positioned child).
        // The gradient+buttons Positioned overlay floats on top so
        // there is never a hard edge — feathering happens inside the
        // scroll area itself.
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.80,
          ),
          child: Stack(
            children: [
              // Scroll content — ShaderMask fades the top edge of the
              // content itself to transparent, so no colour-matching needed.
              ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black],
                  stops: [0.0, 0.07],
                ).createShader(bounds),
                child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 14, 20, _overlayHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Identity header ──────────────────────────
                _ApplicantHeader(app: app),
                const SizedBox(height: 14),

                // ── Academic info (compact card) ─────────────
                _StudentProfileCard(app: app, isDark: isDark),
                const SizedBox(height: 14),

                const Divider(height: 1),
                const SizedBox(height: 14),

                // ── Quick facts strip: commitment + role ─────
                if (app.commitmentLevel != null || app.desiredRole != null) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (app.commitmentLevel != null)
                        _FactChip(
                          icon: _commitmentIcon(app.commitmentLevel),
                          label: _commitmentLabel(app.commitmentLevel),
                          color: AppColors.brand,
                          isDark: isDark,
                        ),
                      if (app.desiredRole != null)
                        _FactChip(
                          icon: Icons.flag_rounded,
                          label: _roleLabel(app.desiredRole),
                          color: AppColors.info,
                          isDark: isDark,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                ],

                // ── Motivation ───────────────────────────────
                _SectionHeader(
                  icon: Icons.format_quote_rounded,
                  title: 'Motivation',
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.brand.withValues(alpha: 0.08)
                        : AppColors.brand.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.brand.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Text(
                    app.reason.isEmpty ? 'No reason provided.' : app.reason,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.55,
                      color: app.reason.isEmpty ? AppColors.greyDark : null,
                      fontStyle:
                          app.reason.isEmpty ? FontStyle.italic : null,
                    ),
                  ),
                ),

                // ── Skills & Interests (combined) ────────────
                if (hasSkillsOrInterests) ...[
                  const SizedBox(height: 16),
                  _SectionHeader(
                    icon: Icons.interests_rounded,
                    title: 'Skills & Interests',
                  ),
                  const SizedBox(height: 8),
                  if (app.skillTags.isNotEmpty) ...[
                    _ChipGroupLabel(
                      label: 'Skills',
                      color: AppColors.brand,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: app.skillTags.map((s) {
                        return _TagChip(label: s, color: AppColors.brand);
                      }).toList(),
                    ),
                    if (app.applicantInterests.isNotEmpty)
                      const SizedBox(height: 10),
                  ],
                  if (app.applicantInterests.isNotEmpty) ...[
                    _ChipGroupLabel(
                      label: 'Interests',
                      color: AppColors.success,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: app.applicantInterests.map((s) {
                        return _TagChip(label: s, color: AppColors.success);
                      }).toList(),
                    ),
                  ],
                ],

                // ── Portfolio ────────────────────────────────
                if (app.portfolioUrl != null) ...[
                  const SizedBox(height: 16),
                  _SectionHeader(
                    icon: Icons.link_rounded,
                    title: 'Portfolio',
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final uri = Uri.tryParse(app.portfolioUrl!);
                      if (uri != null) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.info.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 16,
                            color: AppColors.info,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              app.portfolioUrl!,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.info,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.info,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 4),
              ],
            ),
          ),
              ), // closes ShaderMask

              // ── Bottom gradient + buttons — overlays the scroll area ──
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Feathered fade: transparent → solid scaffold colour
                    IgnorePointer(
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              theme.scaffoldBackgroundColor.withValues(alpha: 0),
                              theme.scaffoldBackgroundColor,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Solid base for the buttons
                    ColoredBox(
                      color: theme.scaffoldBackgroundColor,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isLoading ? null : _handleReject,
                                icon: const Icon(Icons.close_rounded, size: 16),
                                label: const Text('Reject'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.danger,
                                  side: const BorderSide(
                                    color: AppColors.danger,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _isLoading ? null : _handleApprove,
                                icon: _isLoading
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.black,
                                        ),
                                      )
                                    : const Icon(Icons.check_rounded, size: 16),
                                label: Text(
                                  _isLoading ? 'Processing…' : 'Approve',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.brand,
                                  foregroundColor: AppColors.black,
                                  disabledBackgroundColor: AppColors.grey,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Applicant header ──────────────────────────────────────────────────────

class _ApplicantHeader extends StatelessWidget {
  const _ApplicantHeader({required this.app});
  final ClubApplicationModel app;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.brandLight,
          backgroundImage: app.applicantAvatarUrl != null
              ? CachedNetworkImageProvider(app.applicantAvatarUrl!)
              : null,
          child: app.applicantAvatarUrl == null
              ? Text(
                  (app.applicantName?.isNotEmpty == true)
                      ? app.applicantName![0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand,
                    fontSize: 20,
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
                app.applicantName ?? 'Applicant',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (app.applicantEmail != null) ...[
                const SizedBox(height: 2),
                Text(
                  app.applicantEmail!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.greyDark),
                ),
              ],
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 11,
                    color: AppColors.greyDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Applied ${DateFormat('d MMM yyyy').format(app.appliedAt)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.greyDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    Icons.hourglass_bottom_rounded,
                    size: 11,
                    color: _expiryColor(app.expiresAt),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _expiryLabel(app.expiresAt),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _expiryColor(app.expiresAt),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Student academic card ─────────────────────────────────────────────────

class _StudentProfileCard extends StatelessWidget {
  const _StudentProfileCard({required this.app, required this.isDark});
  final ClubApplicationModel app;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final rows = <({String label, String value})>[
      if (app.applicantStudentId != null)
        (label: 'Student ID', value: app.applicantStudentId!),
      if (app.applicantFaculty != null)
        (label: 'Faculty', value: app.applicantFaculty!),
      if (app.applicantProgramme != null)
        (label: 'Programme', value: app.applicantProgramme!),
      if (app.applicantYearOfStudy != null || app.applicantSemester != null)
        (
          label: 'Year / Sem',
          value: [
            if (app.applicantYearOfStudy != null)
              'Year ${app.applicantYearOfStudy}',
            if (app.applicantSemester != null)
              'Semester ${app.applicantSemester}',
          ].join('  ·  '),
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.grey.withValues(alpha: 0.08)
            : AppColors.grey.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: rows.mapIndexed((i, row) {
          final isLast = i == rows.length - 1;
          return Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 88,
                    child: Text(
                      row.label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.value,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (!isLast) ...[
                const SizedBox(height: 7),
                Divider(
                  height: 1,
                  color: AppColors.grey.withValues(alpha: 0.18),
                ),
                const SizedBox(height: 7),
              ],
            ],
          );
        }).toList(),
      ),
    );
  }
}

extension<T> on List<T> {
  List<R> mapIndexed<R>(R Function(int index, T item) f) {
    var i = 0;
    return map((item) => f(i++, item)).toList();
  }
}

// ─── Fact chip (commitment / role) ────────────────────────────────────────

class _FactChip extends StatelessWidget {
  const _FactChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tag chip (skills / interests) ────────────────────────────────────────

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ─── Chip group label ──────────────────────────────────────────────────────

class _ChipGroupLabel extends StatelessWidget {
  const _ChipGroupLabel({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 0.4,
      ),
    );
  }
}

// ─── Section header ────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.greyDark),
        const SizedBox(width: 6),
        Text(
          title.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.greyDark,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}
