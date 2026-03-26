library;

import 'dart:async';
import 'dart:math' show cos, pi, pow;
import 'dart:ui' show ImageFilter;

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _listenForCheckIn());
  }

  @override
  void dispose() {
    _checkInChannel?.unsubscribe();
    _overlayAnim.dispose();
    _restoreBrightness();
    super.dispose();
  }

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
            if (oldCheckedIn == null && newCheckedIn != null && mounted) {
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
        title: const Text(
          'Digital Student ID',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Coin-flip ID card
// ─────────────────────────────────────────────────────────────────────────────

class _IdCard extends StatefulWidget {
  const _IdCard({required this.profile});
  final UserProfileModel profile;

  @override
  State<_IdCard> createState() => _IdCardState();
}

class _IdCardState extends State<_IdCard> with SingleTickerProviderStateMixin {
  double _rotation = 0.0;
  // Tracks rotation at the moment a drag gesture begins.
  double _dragStartRotation = 0.0;
  // Accumulated horizontal drag pixels for the current gesture.
  double _cumulativeDragDx = 0.0;

  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;

  static const double _kFlickThreshold = 400;

  // Power-law exponent: f(t) = π * t^α  where t = |drag| / screenWidth
  // Chosen so that:  f(0.5) = 105°  and  f(1.0) = 180°
  // 0.5^α = 105/180  →  α = log(105/180) / log(0.5) ≈ 0.778
  static const double _kAlpha = 0.778;

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(vsync: this)..addListener(_onSnapTick);
  }

  @override
  void dispose() {
    _snapCtrl.dispose();
    super.dispose();
  }

  void _onSnapTick() {
    final anim = _snapAnim;
    if (anim != null) setState(() => _rotation = anim.value);
  }

  void _onDragStart(DragStartDetails d) {
    _snapCtrl.stop();
    _dragStartRotation = _rotation;
    _cumulativeDragDx = 0.0;
  }

  void _onDragUpdate(DragUpdateDetails d) {
    _cumulativeDragDx += d.delta.dx;
    final screenWidth = MediaQuery.of(context).size.width;
    // Normalised drag: 0 → 0°, 0.5 → 105°, 1.0 → 180°, >1.0 → capped at 180°
    final double t = _cumulativeDragDx.abs() / screenWidth;
    final double angle = (pi * pow(t, _kAlpha)).clamp(0.0, pi);
    // Right drag (dx > 0) decreases rotation; left drag increases it.
    final double sign = _cumulativeDragDx > 0 ? -1.0 : 1.0;
    setState(() => _rotation = _dragStartRotation + sign * angle);
  }

  void _onDragEnd(DragEndDetails d) {
    final pxVel = -d.velocity.pixelsPerSecond.dx;
    final halfTurns = _rotation / pi;

    final double target;
    if (pxVel.abs() > _kFlickThreshold) {
      target = pxVel > 0
          ? (halfTurns.floor() + 1) * pi
          : (halfTurns.ceil() - 1) * pi;
    } else {
      target = halfTurns.round() * pi;
    }

    final dist = (target - _rotation).abs();
    _snapCtrl.duration = Duration(
      milliseconds: (dist / pi * 300 + 150).clamp(150, 650).toInt(),
    );
    _snapAnim = Tween<double>(begin: _rotation, end: target).animate(
      CurvedAnimation(parent: _snapCtrl, curve: Curves.decelerate),
    );
    _snapCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final hasQr = widget.profile.studentId.isNotEmpty;
    final showBack = cos(_rotation) < 0;

    Widget face = showBack
        ? Transform(
            transform: Matrix4.identity()..rotateY(pi),
            alignment: Alignment.center,
            child: _CardBack(profile: widget.profile),
          )
        : _CardFront(profile: widget.profile, hasQr: hasQr);

    return Padding(
      // Generous horizontal margin so the 3D perspective doesn't clip edges.
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: GestureDetector(
        onHorizontalDragStart: hasQr ? _onDragStart : null,
        onHorizontalDragUpdate: hasQr ? _onDragUpdate : null,
        onHorizontalDragEnd: hasQr ? _onDragEnd : null,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(_rotation),
          child: AspectRatio(
            // Portrait card — same proportions as the reference design.
            aspectRatio: 0.72,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 40,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: face,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Front face ──────────────────────────────────────────────────────────────

class _CardFront extends StatelessWidget {
  const _CardFront({required this.profile, required this.hasQr});

  final UserProfileModel profile;
  final bool hasQr;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // White background
        const ColoredBox(color: Colors.white),

        // Centre content: avatar → name → programme → year
        Positioned(
          top: 0,
          left: 16,
          right: 16,
          bottom: 76,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // University name
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.school_rounded,
                    color: AppColors.brand,
                    size: 13,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      profile.universityName ?? 'University',
                      style: const TextStyle(
                        color: AppColors.greyDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Avatar
              CircleAvatar(
                radius: 54,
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
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 18),

              // Student name
              Text(
                profile.fullName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.black,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),

              // Programme
              if (profile.programme != null)
                Text(
                  profile.programme!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.greyDark,
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),

              // Year
              if (profile.yearOfStudy != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Year ${profile.yearOfStudy}',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),

        // Bottom info bar
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _FrontGlassBar(profile: profile, hasQr: hasQr),
        ),
      ],
    );
  }
}

// ─── Front glass bar ─────────────────────────────────────────────────────────

class _FrontGlassBar extends StatelessWidget {
  const _FrontGlassBar({required this.profile, required this.hasQr});

  final UserProfileModel profile;
  final bool hasQr;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0x14000000), width: 1),
        ),
      ),
      child: Row(
        children: [
          // Small avatar
          CircleAvatar(
            radius: 18,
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
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),

          // Student ID + faculty
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  profile.studentId.isNotEmpty
                      ? profile.studentId
                      : 'No student ID',
                  style: const TextStyle(
                    color: AppColors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                if (profile.faculty != null)
                  Text(
                    profile.faculty!,
                    style: const TextStyle(
                      color: AppColors.greyDark,
                      fontSize: 11,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Action pill
          if (hasQr) const _SwipePill() else const _AddIdPill(),
        ],
      ),
    );
  }
}

// ─── Swipe pill (animated, front face) ───────────────────────────────────────

class _SwipePill extends StatefulWidget {
  const _SwipePill();

  @override
  State<_SwipePill> createState() => _SwipePillState();
}

class _SwipePillState extends State<_SwipePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _slide;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _slide = Tween<double>(begin: -4, end: 4).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    _opacity = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => Opacity(
        opacity: _opacity.value,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.black.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.black.withValues(alpha: 0.12),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: Offset(_slide.value, 0),
                child: const Icon(
                  Icons.swipe_rounded,
                  size: 14,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                'Flip for QR',
                style: TextStyle(
                  color: AppColors.black,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Add-ID pill (shown when no student ID) ───────────────────────────────────

class _AddIdPill extends StatelessWidget {
  const _AddIdPill();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.pushNamed(RouteNames.editProfile),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.55),
            width: 1,
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 13, color: Colors.white),
            SizedBox(width: 4),
            Text(
              'Add ID',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Back face ───────────────────────────────────────────────────────────────

class _CardBack extends StatelessWidget {
  const _CardBack({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Deep brand-tinted dark gradient background
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF2A4D3E),
                Color(0xFF1A3330),
                Color(0xFF0D1C18),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
        ),

        // Radial brand glow — top-right corner accent
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.8, -0.8),
                radius: 1.1,
                colors: [
                  AppColors.brand.withValues(alpha: 0.28),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Top label
        Positioned(
          top: 24,
          left: 20,
          right: 20,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                color: Colors.white60,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                profile.universityName ?? 'Scan to Check In',
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        // QR code on a white card — centred
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: QrImageView(
              data: 'clubso://student/${profile.studentId}',
              version: QrVersions.auto,
              size: 158,
              backgroundColor: Colors.white,
            ),
          ),
        ),

        // Bottom frosted glass bar
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _BackGlassBar(profile: profile),
        ),
      ],
    );
  }
}

// ─── Back glass bar ───────────────────────────────────────────────────────────

class _BackGlassBar extends StatelessWidget {
  const _BackGlassBar({required this.profile});

  final UserProfileModel profile;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.white],
        stops: [0.0, 0.42],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
            color: Colors.white.withValues(alpha: 0.08),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      profile.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (profile.studentId.isNotEmpty)
                      Text(
                        profile.studentId,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 12,
                          letterSpacing: 1.4,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Flip-back pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swipe_rounded, size: 13, color: Colors.white60),
                    SizedBox(width: 4),
                    Text(
                      'Flip back',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
