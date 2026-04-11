/// Dashboard Header Component.
///
/// Displays page title, notification bell, emergency kill-switch, and admin badge.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/core/controllers/navigation_controller.dart';
import 'package:clubso/core/services/supabase_service.dart';
import '../models/admin_notification_model.dart';
import '../providers/notification_providers.dart';

/// Header for the admin dashboard with emergency lockdown.
class DashboardHeader extends ConsumerStatefulWidget {
  const DashboardHeader({super.key});

  @override
  ConsumerState<DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends ConsumerState<DashboardHeader> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _notificationOverlay;
  final _overlayKey = GlobalKey<_NotificationOverlayState>();

  // ── Overlay management ────────────────────────────────────────────

  void _toggleNotifications() {
    if (_notificationOverlay != null) {
      _animatedClose();
      return;
    }
    _notificationOverlay = OverlayEntry(
      builder: (ctx) => _NotificationOverlay(
        key: _overlayKey,
        layerLink: _layerLink,
        onClose: _animatedClose,
      ),
    );
    Overlay.of(context).insert(_notificationOverlay!);
    setState(() {});
  }

  /// Plays the exit animation then removes the overlay.
  void _animatedClose() {
    _overlayKey.currentState?.animateClose(_removeOverlay);
  }

  void _removeOverlay() {
    _notificationOverlay?.remove();
    _notificationOverlay = null;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  // ── Dialogs ───────────────────────────────────────────────────────

  Future<void> _showEmergencyLockdownDialog(
    BuildContext context,
    WidgetRef ref,
    bool currentState,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: colorScheme.error,
          size: 48,
        ),
        title: Text(
          currentState
              ? 'Deactivate Emergency Lockdown?'
              : 'Activate Emergency Lockdown?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              currentState
                  ? 'This will restore normal system operations.'
                  : 'This will immediately:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (!currentState) ...[
              const SizedBox(height: 12),
              _buildWarningItem(context, 'Suspend all student login access'),
              _buildWarningItem(context, 'Freeze all event check-ins'),
              _buildWarningItem(context, 'Lock club registration system'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'This is a critical security action. Only use in emergencies.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(dashboardNavigationProvider.notifier)
                  .toggleEmergencyLockdown();
              Navigator.of(context).pop();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Icon(
                        currentState ? Icons.check_circle : Icons.lock,
                        color: AppColors.white,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          currentState
                              ? 'Emergency lockdown deactivated'
                              : 'Emergency lockdown activated',
                        ),
                      ),
                    ],
                  ),
                  backgroundColor: currentState
                      ? AppColors.success
                      : AppColors.danger,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: currentState
                  ? colorScheme.primary
                  : colorScheme.error,
            ),
            child: Text(currentState ? 'Deactivate' : 'Activate'),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningItem(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.circle, size: 6),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.danger, size: 22),
            SizedBox(width: 10),
            Text('Sign Out'),
          ],
        ),
        content: const Text(
          'You will be returned to the login screen. Any unsaved changes will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await SupabaseService.signOut();
  }

  // ── Notification Bell ─────────────────────────────────────────────

  Widget _buildNotificationBell() {
    final isOpen = _notificationOverlay != null;
    final count = ref.watch(adminUnreadCountProvider);

    return CompositedTransformTarget(
      link: _layerLink,
      child: IconButton(
        onPressed: _toggleNotifications,
        tooltip: 'Notifications',
        style: isOpen
            ? IconButton.styleFrom(
                backgroundColor: AppColors.brand.withValues(alpha: 0.1),
              )
            : null,
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text(
            count > 99 ? '99+' : '$count',
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppColors.danger,
          child: Icon(
            count > 0
                ? Icons.notifications_active_rounded
                : Icons.notifications_outlined,
            color: isOpen
                ? AppColors.brand
                : count > 0
                ? AppColors.danger
                : AppColors.greyDark,
            size: 24,
          ),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final navigationState = ref.watch(dashboardNavigationProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Page Title
          Text(
            navigationState.currentDestination.title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),

          const Spacer(),

          // Emergency Kill-Switch
          _EmergencyLockdownButton(
            isActive: navigationState.isEmergencyLockdownActive,
            onTap: () => _showEmergencyLockdownDialog(
              context,
              ref,
              navigationState.isEmergencyLockdownActive,
            ),
          ),
          const SizedBox(width: 16),

          // Notification Bell
          _buildNotificationBell(),

          const SizedBox(width: 16),

          // Logout
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sign out',
            color: AppColors.greyDark,
            onPressed: () => _showLogoutDialog(context),
          ),
        ],
      ),
    );
  }
}

// ── Emergency Lockdown Button ──────────────────────────────────────

/// Theme-independent emergency lockdown button.
///
/// Uses fixed [AppColors.danger] / [AppColors.white] so it renders
/// correctly in both light and dark themes without relying on [ColorScheme].
class _EmergencyLockdownButton extends StatelessWidget {
  const _EmergencyLockdownButton({required this.isActive, required this.onTap});

  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? AppColors.danger : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? AppColors.danger
                : AppColors.danger.withValues(alpha: 0.45),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? Icons.lock_rounded : Icons.shield_outlined,
              color: isActive ? AppColors.white : AppColors.danger,
              size: 18,
            ),
            const SizedBox(width: 10),
            Text(
              'EMERGENCY LOCKDOWN',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: isActive ? AppColors.white : AppColors.danger,
              ),
            ),
            const SizedBox(width: 14),
            // Custom pill toggle — no Flutter Switch, no theme dependency
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeInOut,
              width: 42,
              height: 24,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.white.withValues(alpha: 0.25)
                    : AppColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isActive
                      ? AppColors.white.withValues(alpha: 0.5)
                      : AppColors.danger.withValues(alpha: 0.4),
                  width: 1.5,
                ),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeInOut,
                alignment: isActive
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.white
                        : AppColors.danger.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Notification Overlay ───────────────────────────────────────────

/// Full-screen overlay: click-outside barrier + anchored dropdown with
/// fade + scale animation on enter/exit.
class _NotificationOverlay extends StatefulWidget {
  const _NotificationOverlay({
    super.key,
    required this.layerLink,
    required this.onClose,
  });

  final LayerLink layerLink;
  final VoidCallback onClose;

  @override
  State<_NotificationOverlay> createState() => _NotificationOverlayState();
}

class _NotificationOverlayState extends State<_NotificationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  /// Stored so [dispose] can fire it if animation is interrupted mid-exit.
  VoidCallback? _pendingClose;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  /// Reverses the animation then calls [onComplete].
  ///
  /// If the widget is disposed before the animation finishes (e.g. due to a
  /// Flutter error recovery), [onComplete] is still guaranteed to be called
  /// from [dispose] so the [OverlayEntry] is always cleaned up.
  void animateClose(VoidCallback onComplete) {
    if (!mounted) {
      onComplete();
      return;
    }
    _pendingClose = onComplete;
    _controller.reverse(from: _controller.value).whenComplete(() {
      _pendingClose = null;
      onComplete();
    });
  }

  @override
  void dispose() {
    // If the animation was still running (e.g. Flutter error recovery removed
    // the element), fire the pending close so the OverlayEntry is removed.
    final pending = _pendingClose;
    _pendingClose = null;
    _controller.dispose();
    super.dispose();
    pending?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Barrier — close on outside tap
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onClose,
            behavior: HitTestBehavior.opaque,
            child: const SizedBox.expand(),
          ),
        ),
        // Dropdown anchored to the bell's bottom-right corner
        CompositedTransformFollower(
          link: widget.layerLink,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomRight,
          followerAnchor: Alignment.topRight,
          offset: const Offset(0, 8),
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              alignment: Alignment.topRight,
              child: _NotificationDropdownPanel(onClose: widget.onClose),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Notification Dropdown Panel ────────────────────────────────────

/// Vercel-style notification dropdown card.
class _NotificationDropdownPanel extends ConsumerWidget {
  const _NotificationDropdownPanel({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final notificationsAsync = ref.watch(adminNotificationsProvider);
    final controller = ref.read(notificationControllerProvider);

    return Material(
      elevation: 0,
      color: Colors.transparent,
      child: Container(
        width: 380,
        constraints: const BoxConstraints(maxHeight: 520),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colorScheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              spreadRadius: 0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Text(
                      'Notifications',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => controller.markAllAsRead(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.brand,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        minimumSize: Size.zero,
                      ),
                      child: const Text('Mark all read'),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 17),
                      onPressed: onClose,
                      color: colorScheme.onSurfaceVariant,
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: colorScheme.outlineVariant,
              ),
              // ── List ────────────────────────────────────────────
              Flexible(
                child: notificationsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 20,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Failed to load notifications',
                            style: TextStyle(
                              color: colorScheme.error,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$err',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(adminNotificationsProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (notifications) => notifications.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 44),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 36,
                                color: colorScheme.outlineVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No notifications',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "You're all caught up!",
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: notifications.length,
                          separatorBuilder: (context, index) => Divider(
                            height: 1,
                            thickness: 1,
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                          itemBuilder: (context, index) =>
                              _NotificationItemTile(
                                notification: notifications[index],
                              ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Notification Item Tile ─────────────────────────────────────────

/// Individual notification row inside the dropdown.
class _NotificationItemTile extends ConsumerWidget {
  const _NotificationItemTile({required this.notification});

  final AdminNotificationModel notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final controller = ref.read(notificationControllerProvider);

    return InkWell(
      onTap: () {
        if (!notification.isRead) controller.markAsRead(notification.id);
      },
      child: Container(
        color: notification.isRead
            ? null
            : AppColors.brand.withValues(alpha: 0.05),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Unread indicator dot
            SizedBox(
              width: 10,
              child: notification.isRead
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.brand,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 4),
            // Type icon badge
            _buildIconBadge(notification.type),
            const SizedBox(width: 12),
            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: notification.isRead
                          ? FontWeight.w500
                          : FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notification.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _formatTime(notification.createdAt),
                    style: TextStyle(fontSize: 11, color: colorScheme.outline),
                  ),
                ],
              ),
            ),
            // Context menu
            PopupMenuButton<void>(
              icon: Icon(
                Icons.more_horiz_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: () => controller.markAsRead(notification.id),
                  child: Row(
                    children: [
                      Icon(
                        notification.isRead ? Icons.mail_outline : Icons.mail,
                        size: 16,
                        color: colorScheme.onSurface,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        notification.isRead ? 'Mark unread' : 'Mark as read',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  onTap: () => controller.deleteNotification(notification.id),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 16,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Delete',
                        style: TextStyle(fontSize: 13, color: AppColors.danger),
                      ),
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

  Widget _buildIconBadge(AdminNotificationType type) {
    final (iconData, color) = switch (type) {
      AdminNotificationType.conflictAlert => (
        Icons.warning_rounded,
        AppColors.danger,
      ),
      AdminNotificationType.healthWarning => (
        Icons.health_and_safety_rounded,
        AppColors.warning,
      ),
      AdminNotificationType.eventPending => (
        Icons.event_rounded,
        AppColors.brand,
      ),
      AdminNotificationType.clubPending => (
        Icons.groups_rounded,
        AppColors.brand,
      ),
      AdminNotificationType.contentModeration => (
        Icons.flag_rounded,
        AppColors.danger,
      ),
      AdminNotificationType.info => (Icons.info_rounded, AppColors.greyDark),
    };

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(iconData, color: color, size: 17),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dateTime);
  }
}
