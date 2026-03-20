/// Safety Center Screen — Global Kill-Switch Control.
///
/// Admin dashboard screen for managing the emergency lockdown.
/// Only accessible to Super Admin role.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/controllers/governance_providers.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/governance_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../services/identity_reveal_service.dart';

/// Safety center with emergency lockdown toggle.
class SafetyCenterScreen extends ConsumerStatefulWidget {
  const SafetyCenterScreen({super.key});

  @override
  ConsumerState<SafetyCenterScreen> createState() => _SafetyCenterScreenState();
}

class _SafetyCenterScreenState extends ConsumerState<SafetyCenterScreen> {
  final _reasonController = TextEditingController();
  bool _isProcessing = false;

  // God Mode — Identity Trace state
  final _entityIdController = TextEditingController();
  bool _isRevealing = false;
  RevealedIdentity? _revealedIdentity;
  String? _revealError;

  @override
  void dispose() {
    _reasonController.dispose();
    _entityIdController.dispose();
    super.dispose();
  }

  Future<void> _activateEmergency() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please provide a reason for the emergency lockdown.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmed = await _showConfirmationDialog(activating: true);
    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);

    try {
      final service = ref.read(governanceServiceProvider);
      await service.activateEmergency(reason);

      // FR 1.3 — Audit Trail (fire-and-forget)
      AuditService.instance.logAction(
        action: 'SYSTEM_SHUTDOWN',
        entity: 'system',
        description: 'Emergency lockdown activated',
        metadata: {'reason': reason},
      );

      if (!mounted) return;
      _reasonController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.lock, color: AppColors.white),
              SizedBox(width: 12),
              Text('Emergency lockdown activated'),
            ],
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to activate lockdown: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _deactivateEmergency() async {
    final confirmed = await _showConfirmationDialog(activating: false);
    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);

    try {
      final service = ref.read(governanceServiceProvider);
      await service.deactivateEmergency();

      // FR 1.3 — Audit Trail (fire-and-forget)
      AuditService.instance.logAction(
        action: 'SYSTEM_RESTORE',
        entity: 'system',
        description: 'Emergency lockdown deactivated',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.white),
              SizedBox(width: 12),
              Text('Emergency lockdown deactivated'),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to deactivate lockdown: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<bool?> _showConfirmationDialog({required bool activating}) {
    final colorScheme = Theme.of(context).colorScheme;

    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          activating ? Icons.warning_amber_rounded : Icons.check_circle,
          color: activating ? colorScheme.error : AppColors.success,
          size: 48,
        ),
        title: Text(
          activating
              ? 'Activate Emergency Lockdown?'
              : 'Deactivate Emergency Lockdown?',
        ),
        content: Text(
          activating
              ? 'This will immediately suspend all student access, '
                    'freeze event check-ins, and lock the registration system. '
                    'Only Super Admins can reverse this action.'
              : 'This will restore normal system operations. '
                    'All student services will resume immediately.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: activating
                  ? colorScheme.error
                  : AppColors.success,
            ),
            child: Text(activating ? 'ACTIVATE' : 'Deactivate'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncStatus = ref.watch(systemStatusProvider);
    final colorScheme = Theme.of(context).colorScheme;

    final status = asyncStatus.when(
      data: (s) => s,
      loading: () => SystemStatus.normal,
      error: (_, _) => SystemStatus.normal,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────
          Text(
            'Safety Center',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Global Kill-Switch — FR 1.2',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),

          const SizedBox(height: 28),

          // ── Status Card ─────────────────────────────
          _buildStatusCard(context, status),

          const SizedBox(height: 24),

          // ── Toggle Control ──────────────────────────
          if (status.isEmergency)
            _buildDeactivateSection(context)
          else
            _buildActivateSection(context),

          const SizedBox(height: 32),

          // ── God Mode — Identity Trace ─────────────
          _buildGodModeSection(context),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context, SystemStatus status) {
    final isActive = status.isEmergency;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.danger.withValues(alpha: 0.08)
            : AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive
              ? AppColors.danger.withValues(alpha: 0.3)
              : AppColors.success.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          // Status Icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: (isActive ? AppColors.danger : AppColors.success)
                  .withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isActive ? Icons.emergency : Icons.verified_user_rounded,
              color: isActive ? AppColors.danger : AppColors.success,
              size: 28,
            ),
          ),

          const SizedBox(width: 20),

          // Status Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isActive ? 'EMERGENCY ACTIVE' : 'SYSTEM NORMAL',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isActive ? AppColors.danger : AppColors.success,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isActive
                      ? 'Student ecosystem is currently suspended.'
                      : 'All systems operational. No active emergencies.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (isActive && status.reason.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Reason: ${status.reason}',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.danger.withValues(alpha: 0.8),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (status.updatedAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Last updated: ${_formatTime(status.updatedAt!)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivateSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activate Emergency Lockdown',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Provide a reason before activating. This will immediately '
            'suspend all student access across the platform.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),

          // Reason Input
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Emergency reason (required)...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
            ),
          ),

          const SizedBox(height: 16),

          // Activate Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _isProcessing ? null : _activateEmergency,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.emergency, size: 22),
              label: Text(
                _isProcessing ? 'PROCESSING...' : 'ACTIVATE EMERGENCY LOCKDOWN',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeactivateSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Deactivate Emergency Lockdown',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'This will restore all student services and resume normal operations.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _isProcessing ? null : _deactivateEmergency,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle, size: 22),
              label: Text(
                _isProcessing ? 'PROCESSING...' : 'DEACTIVATE LOCKDOWN',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // God Mode — Identity Trace
  // ============================================================

  Future<void> _handleReveal() async {
    final entityId = _entityIdController.text.trim();
    if (entityId.isEmpty) return;

    setState(() {
      _isRevealing = true;
      _revealedIdentity = null;
      _revealError = null;
    });

    try {
      final identity =
          await IdentityRevealService.instance.revealIdentity(entityId);
      if (!mounted) return;
      setState(() => _revealedIdentity = identity);
    } catch (e) {
      if (!mounted) return;
      setState(() => _revealError = e.toString());
    } finally {
      if (mounted) setState(() => _isRevealing = false);
    }
  }

  // ── God Mode card ──────────────────────────────────────────────────────────

  // Design tokens for the restricted section
  static const _kDarkBg = Color(0xFF0F172A);     // slate-900
  static const _kDarkCard = Color(0xFF1E293B);   // slate-800
  static const _kDarkBorder = Color(0xFF7F1D1D); // red-900
  static const _kBadgeRed = Color(0xFFDC2626);   // red-600
  static const _kRevealBg = Color(0xFF052E16);   // emerald-950
  static const _kRevealText = Color(0xFF4ADE80); // green-400
  static const _kRevealLabel = Color(0xFF6EE7B7); // emerald-300

  Widget _buildGodModeSection(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _kDarkBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kDarkBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _kBadgeRed.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Restricted header ─────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: _kBadgeRed.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              border: Border(
                bottom: BorderSide(
                  color: _kBadgeRed.withValues(alpha: 0.25),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _kBadgeRed.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.policy_rounded,
                    color: _kBadgeRed,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'GOD MODE — IDENTITY TRACE',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: _kBadgeRed,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _kBadgeRed,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'RESTRICTED',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppColors.white,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Super Admin only. Every lookup is permanently logged.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Body ─────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter the UUID of a post or event to reveal the underlying '
                  'student identity. The action is immutable — the audit trail '
                  'cannot be deleted.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.white.withValues(alpha: 0.55),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),

                // Input + button row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _entityIdController,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 13,
                          fontFamily: 'monospace',
                        ),
                        decoration: InputDecoration(
                          hintText: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx',
                          hintStyle: TextStyle(
                            color: AppColors.white.withValues(alpha: 0.25),
                            fontSize: 13,
                            fontFamily: 'monospace',
                          ),
                          prefixIcon: Icon(
                            Icons.fingerprint_rounded,
                            color: AppColors.white.withValues(alpha: 0.4),
                            size: 20,
                          ),
                          filled: true,
                          fillColor: _kDarkCard,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: AppColors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: AppColors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: _kBadgeRed,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                        onSubmitted: (_) => _handleReveal(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _isRevealing ? null : _handleReveal,
                        style: FilledButton.styleFrom(
                          backgroundColor: _kBadgeRed,
                          foregroundColor: AppColors.white,
                          disabledBackgroundColor:
                              _kBadgeRed.withValues(alpha: 0.35),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            letterSpacing: 0.4,
                          ),
                        ),
                        icon: _isRevealing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Icon(Icons.search_rounded, size: 18),
                        label: Text(
                          _isRevealing ? 'TRACING...' : 'TRACE IDENTITY',
                        ),
                      ),
                    ),
                  ],
                ),

                // Error state
                if (_revealError != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _kBadgeRed.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _kBadgeRed.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: _kBadgeRed,
                          size: 16,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _revealError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _kBadgeRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Result card
                if (_revealedIdentity != null) ...[
                  const SizedBox(height: 14),
                  _buildRevealResultCard(_revealedIdentity!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevealResultCard(RevealedIdentity identity) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _kRevealBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _kRevealText.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_open_rounded,
                  color: _kRevealText,
                  size: 15,
                ),
                const SizedBox(width: 8),
                const Text(
                  'IDENTITY RESOLVED',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: _kRevealText,
                    letterSpacing: 0.7,
                  ),
                ),
                const Spacer(),
                Text(
                  identity.sourceTable.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _kRevealText.withValues(alpha: 0.55),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: _kRevealText.withValues(alpha: 0.12),
          ),

          // Data rows
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDataRow('Full Name', identity.fullName),
                _buildDataRow('Email', identity.email),
                _buildDataRow('Student ID', identity.studentId),
                _buildDataRow('Creator UUID', identity.creatorId),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: _kRevealLabel.withValues(alpha: 0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: _kRevealText,
                fontWeight: FontWeight.w600,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
