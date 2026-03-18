library;

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/dev_tools_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../notification/models/notification_model.dart';
import '../../notification/repositories/notification_repository.dart';
import '../models/user_profile_model.dart';
import '../providers/profile_provider.dart';

class DigitalIdScreen extends ConsumerStatefulWidget {
  const DigitalIdScreen({super.key});

  @override
  ConsumerState<DigitalIdScreen> createState() => _DigitalIdScreenState();
}

class _DigitalIdScreenState extends ConsumerState<DigitalIdScreen>
    with SingleTickerProviderStateMixin {
  double? _previousBrightness;
  RealtimeChannel? _checkInChannel;
  bool _showCheckedInOverlay = false;
  String? _checkedInEventTitle;
  late final AnimationController _overlayAnim;

  @override
  void initState() {
    super.initState();
    _boostBrightness();
    _overlayAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    // Start listening after the first frame so profile is available.
    WidgetsBinding.instance.addPostFrameCallback((_) => _listenForCheckIn());
  }

  @override
  void dispose() {
    _checkInChannel?.unsubscribe();
    _overlayAnim.dispose();
    _restoreBrightness();
    super.dispose();
  }

  /// Subscribe to realtime changes on event_registrations for this student.
  /// When `checked_in_at` transitions from null → non-null, show a
  /// celebratory overlay so the student knows they've been scanned.
  void _listenForCheckIn() {
    final profile = ref.read(profileProvider).profile;
    if (profile == null) return;

    _checkInChannel = SupabaseService.client
        .channel('digital_id_checkin_${profile.profileId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: Tables.eventRegistrations,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'profile_id',
            value: profile.profileId,
          ),
          callback: (payload) {
            final oldCheckedIn = payload.oldRecord['checked_in_at'];
            final newCheckedIn = payload.newRecord['checked_in_at'];

            // Only fire when checked_in_at goes from null to non-null.
            if (oldCheckedIn == null && newCheckedIn != null && mounted) {
              // Try to fetch the event title for a richer message.
              final eventId = payload.newRecord['event_id'] as String?;
              _fetchEventTitleAndShowOverlay(eventId);
            }
          },
        )
        .subscribe();
  }

  Future<void> _fetchEventTitleAndShowOverlay(String? eventId) async {
    String? title;
    if (eventId != null) {
      try {
        final row = await SupabaseService.from(Tables.event)
            .select('title')
            .eq('id', eventId)
            .maybeSingle();
        title = row?['title'] as String?;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _checkedInEventTitle = title;
      _showCheckedInOverlay = true;
    });
    _overlayAnim.forward(from: 0);
    // Auto-dismiss after 5 seconds.
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _overlayAnim.reverse().then((_) {
          if (mounted) setState(() => _showCheckedInOverlay = false);
        });
      }
    });
  }

  Future<void> _boostBrightness() async {
    try {
      _previousBrightness = await ScreenBrightness().current;
      await ScreenBrightness().setScreenBrightness(1.0);
    } catch (_) {}
  }

  Future<void> _restoreBrightness() async {
    try {
      if (_previousBrightness != null) {
        await ScreenBrightness().setScreenBrightness(_previousBrightness!);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).profile;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.white,
        title: const Text('Digital Student ID'),
        actions: [
          if (ref.watch(devToolsEnabledProvider) && profile != null)
            IconButton(
              icon: const Icon(
                Icons.notifications_active_outlined,
                color: Colors.amber,
              ),
              tooltip: 'DEV: Send test notification',
              onPressed: () => showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (_) =>
                    _DevNotificationSheet(profileId: profile.profileId),
              ),
            ),
        ],
      ),
      body: profile == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
          : Stack(
              children: [
                Center(child: _IdCard(profile: profile)),
                if (_showCheckedInOverlay)
                  _CheckedInOverlay(
                    animation: _overlayAnim,
                    eventTitle: _checkedInEventTitle,
                  ),
              ],
            ),
    );
  }
}

/// Full-screen celebratory overlay shown when the student gets scanned.
class _CheckedInOverlay extends StatelessWidget {
  const _CheckedInOverlay({required this.animation, this.eventTitle});

  final Animation<double> animation;
  final String? eventTitle;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: Container(
        color: Colors.black87,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: CurvedAnimation(
                  parent: animation,
                  curve: Curves.elasticOut,
                ),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: AppColors.brand,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: AppColors.black,
                    size: 56,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Checked In!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (eventTitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  eventTitle!,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IdCard extends StatelessWidget {
  const _IdCard({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.3),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.school, color: AppColors.black, size: 24),
                const SizedBox(width: 8),
                Text(
                  profile.universityName ?? 'University',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.brandLight,
                  backgroundImage: profile.avatarUrl != null
                      ? CachedNetworkImageProvider(profile.avatarUrl!)
                      : null,
                  child: profile.avatarUrl == null
                      ? Text(
                          profile.fullName.isNotEmpty
                              ? profile.fullName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.white,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.fullName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (profile.studentId.isNotEmpty)
                        _Field(label: 'Student ID', value: profile.studentId),
                      if (profile.faculty != null)
                        _Field(label: 'Faculty', value: profile.faculty!),
                      if (profile.programme != null)
                        _Field(label: 'Programme', value: profile.programme!),
                      if (profile.yearOfStudy != null)
                        _Field(
                          label: 'Year',
                          value: 'Year ${profile.yearOfStudy}',
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // QR (or prompt if student ID not yet set)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: profile.studentId.isEmpty
                ? _MissingStudentIdPrompt()
                : QrImageView(
                    data: 'clubso://student/${profile.studentId}',
                    version: QrVersions.auto,
                    size: 140,
                    backgroundColor: AppColors.white,
                  ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Center(
              child: Text(
                'CLUBSO · Student Card',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.brandDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown in place of the QR when the student hasn't set their university ID.
class _MissingStudentIdPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.badge_outlined, color: AppColors.warning, size: 32),
          const SizedBox(height: 8),
          Text(
            'University ID required',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Add your student ID number to generate your check-in QR.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () => context.pushNamed(RouteNames.editProfile),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.warning.withValues(alpha: 0.2),
              foregroundColor: AppColors.greyDark,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Add Student ID',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: AppColors.greyDark, fontSize: 11),
          children: [
            TextSpan(text: '$label: '),
            TextSpan(
              text: value,
              style: const TextStyle(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DEV: Send test notification sheet (debug builds only)
// ─────────────────────────────────────────────────────────────────────────────

class _DevNotificationSheet extends StatefulWidget {
  const _DevNotificationSheet({required this.profileId});

  final String profileId;

  @override
  State<_DevNotificationSheet> createState() => _DevNotificationSheetState();
}

class _DevNotificationSheetState extends State<_DevNotificationSheet> {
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
    setState(() => _sendingType = type.value);
    try {
      await NotificationRepository.instance.sendNotification(
        recipientProfileId: widget.profileId,
        type: type,
        title: '[DEV] $title',
        body: body,
      );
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
