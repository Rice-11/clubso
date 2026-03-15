/// Persistent DEV tools strip rendered below the bottom nav bar.
///
/// Enabled via --dart-define=SHOW_DEV_TOOLS=true — wrap usage in [kShowDevTools] guards.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'theme/theme.dart';
import 'widgets/app_toast.dart';
import '../features/mobile/badges/models/badge_model.dart';
import '../features/mobile/badges/providers/badge_providers.dart';
import '../features/mobile/badges/repositories/badge_repository.dart';
import '../features/mobile/event/models/event_registration_model.dart';
import '../features/mobile/event/repositories/event_repository.dart';
import '../features/mobile/notification/models/notification_model.dart';
import '../features/mobile/notification/providers/notification_providers.dart';
import '../features/mobile/notification/repositories/notification_repository.dart';
import '../features/mobile/profile/providers/profile_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DEV Bar
// ─────────────────────────────────────────────────────────────────────────────

class DevToolsBar extends ConsumerWidget {
  const DevToolsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: 34,
      color: Colors.amber.shade800,
      child: Row(
        children: [
          const SizedBox(width: 10),
          const Icon(Icons.bug_report, size: 14, color: Colors.black87),
          const SizedBox(width: 4),
          const Text(
            'DEV',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
              letterSpacing: 1.2,
            ),
          ),
          const Spacer(),
          _DevChip(
            icon: Icons.qr_code_scanner,
            label: 'Check-in',
            onTap: () => _showSheet(context, const DevCheckInSheet()),
          ),
          const SizedBox(width: 6),
          _DevChip(
            icon: Icons.military_tech_outlined,
            label: 'Badge',
            onTap: () => _showSheet(context, const _DevBadgeSheet()),
          ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }

  void _showSheet(BuildContext context, Widget sheet) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => sheet,
    );
  }
}

class _DevChip extends StatelessWidget {
  const _DevChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: Colors.black87),
            const SizedBox(width: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEV: Force Check-in Sheet
// Enter an event ID → see registered attendees → tap to force check-in,
// bypassing the normal ±30-min time window.
// ─────────────────────────────────────────────────────────────────────────────

class DevCheckInSheet extends StatefulWidget {
  const DevCheckInSheet({super.key, this.initialEventId});

  /// Pre-populate the event ID when opened from the scanner screen.
  final String? initialEventId;

  @override
  State<DevCheckInSheet> createState() => DevCheckInSheetState();
}

class DevCheckInSheetState extends State<DevCheckInSheet> {
  late final TextEditingController _controller;
  List<EventRegistrationModel>? _regs;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialEventId ?? '');
    if (widget.initialEventId != null) _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = _controller.text.trim();
    if (id.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
      _regs = null;
    });
    try {
      final all = await EventRepository.instance.getEventRegistrations(id);
      if (!mounted) return;
      setState(() {
        _regs = all
            .where((r) => r.status == RegistrationStatus.registered)
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to load: $e';
      });
    }
  }

  Future<void> _forceCheckIn(EventRegistrationModel reg) async {
    try {
      await EventRepository.instance.devForceCheckIn(reg.id);
      if (!mounted) return;
      setState(() => _regs = _regs!.where((r) => r.id != reg.id).toList());
      AppToast.showSuccess(
        context,
        'Checked in ${reg.studentName ?? 'Student'}',
      );
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Check-in failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.bug_report, size: 16, color: Colors.amber),
              const SizedBox(width: 6),
              Text(
                'DEV — Force Check-in',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Bypasses the ±30 min time window. Registered attendees only.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: 'Paste Event ID (UUID)',
                    hintStyle: const TextStyle(fontSize: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    isDense: true,
                  ),
                  style: const TextStyle(fontSize: 13),
                  onSubmitted: (_) => _load(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _loading ? null : _load,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber.shade800,
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black87,
                        ),
                      )
                    : const Text('Load', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ],
          if (_regs != null) ...[
            const SizedBox(height: 10),
            if (_regs!.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('No registered attendees')),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.35,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _regs!.length,
                  itemBuilder: (_, i) {
                    final reg = _regs![i];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.person_outline, size: 20),
                      title: Text(
                        reg.studentName ?? 'Student',
                        style: theme.textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        reg.studentId ?? reg.studentEmail ?? '',
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: AppColors.brandDark,
                      ),
                      onTap: () => _forceCheckIn(reg),
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEV: Send Test Notification Sheet
// Fires any notification type directly to the current user's notification centre.
// ─────────────────────────────────────────────────────────────────────────────

class DevNotificationSheet extends ConsumerStatefulWidget {
  const DevNotificationSheet({super.key});

  @override
  ConsumerState<DevNotificationSheet> createState() =>
      _DevNotificationSheetState();
}

class _DevNotificationSheetState extends ConsumerState<DevNotificationSheet> {
  static const _types = [
    (
      NotificationType.eventReminder,
      '📅',
      'Event Reminder',
      'Your event starts in 1 hour.',
    ),
    (
      NotificationType.applicationApproved,
      '✅',
      'Application Approved',
      'Your club application has been approved!',
    ),
    (
      NotificationType.applicationRejected,
      '❌',
      'Application Rejected',
      'Your club application was not successful this time.',
    ),
    (
      NotificationType.badgeEarned,
      '🏅',
      'Badge Earned',
      'You earned the First Steps badge!',
    ),
    (
      NotificationType.announcementPosted,
      '📣',
      'Announcement',
      'Your club just posted a new announcement.',
    ),
    (
      NotificationType.emergencyAlert,
      '🚨',
      'Emergency Alert',
      'This is a test emergency alert.',
    ),
  ];

  String? _sendingType;

  Future<void> _send(NotificationType type, String title, String body) async {
    final profileId = ref.read(profileProvider).profile?.profileId;
    if (profileId == null) return;
    setState(() => _sendingType = type.value);
    try {
      await NotificationRepository.instance.sendNotification(
        recipientProfileId: profileId,
        type: type,
        title: '[DEV] $title',
        body: body,
      );
      // Reload so the bell badge updates immediately.
      await ref.read(notificationsProvider.notifier).load(profileId);
      if (mounted) {
        Navigator.pop(context);
        AppToast.showSuccess(context, 'Notification sent — check the bell');
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed: $e');
        setState(() => _sendingType = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.bug_report, size: 16, color: Colors.amber),
              const SizedBox(width: 6),
              Text(
                'DEV — Send Test Notification',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Delivers directly to your notification centre.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 14),
          for (final (type, emoji, title, body) in _types)
            ListTile(
              dense: true,
              leading: Text(emoji, style: const TextStyle(fontSize: 20)),
              title: Text(title, style: theme.textTheme.bodyMedium),
              trailing: _sendingType == type.value
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.amber,
                      ),
                    )
                  : const Icon(
                      Icons.send_outlined,
                      size: 18,
                      color: AppColors.brandDark,
                    ),
              onTap: _sendingType != null
                  ? null
                  : () => _send(type, title, body),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEV: Badge Award Sheet
// Pick any badge from the full catalogue and award it directly to your account.
// Idempotent — silently skips if already earned.
// ─────────────────────────────────────────────────────────────────────────────

class _DevBadgeSheet extends ConsumerStatefulWidget {
  const _DevBadgeSheet();

  @override
  ConsumerState<_DevBadgeSheet> createState() => _DevBadgeSheetState();
}

class _DevBadgeSheetState extends ConsumerState<_DevBadgeSheet> {
  String? _awardingId;

  Future<void> _award(BadgeModel badge) async {
    final profileId = ref.read(profileProvider).profile?.profileId;
    if (profileId == null) return;
    setState(() => _awardingId = badge.id);
    try {
      await BadgeRepository.instance.awardBadge(
        profileId: profileId,
        badgeId: badge.id,
        awardedForType: 'dev_test',
      );
      if (mounted) AppToast.showSuccess(context, 'Awarded: ${badge.name}');
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed: $e');
    } finally {
      if (mounted) setState(() => _awardingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgesAsync = ref.watch(allBadgesProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.bug_report, size: 16, color: Colors.amber),
              const SizedBox(width: 6),
              Text(
                'DEV — Award Badge',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Award any badge directly to your account. Skips if already earned.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 14),
          badgesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: Colors.amber),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Failed to load badges: $e',
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            ),
            data: (badges) => ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: badges.length,
                itemBuilder: (_, i) {
                  final badge = badges[i];
                  final isAwarding = _awardingId == badge.id;
                  return ListTile(
                    dense: true,
                    leading: Text(
                      badge.category.emoji,
                      style: const TextStyle(fontSize: 20),
                    ),
                    title: Text(badge.name, style: theme.textTheme.bodyMedium),
                    subtitle: Text(
                      badge.category.displayLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                    trailing: isAwarding
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.amber,
                            ),
                          )
                        : const Icon(
                            Icons.add_circle_outline,
                            size: 20,
                            color: AppColors.brandDark,
                          ),
                    onTap: (_awardingId != null) ? null : () => _award(badge),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
