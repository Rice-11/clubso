/// Safety Center Screen — Global Kill-Switch + Granular Facility Lockdown.
///
/// Admin dashboard screen for managing emergency lockdowns (campus-wide and
/// per-venue). Only accessible to Super Admin role.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/controllers/governance_providers.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../core/services/governance_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../mobile/event/models/venue_model.dart';
import '../providers/venue_lockdown_providers.dart';
import '../services/identity_reveal_service.dart';

/// Safety center with emergency lockdown toggle and granular venue control.
class SafetyCenterScreen extends ConsumerStatefulWidget {
  const SafetyCenterScreen({super.key});

  @override
  ConsumerState<SafetyCenterScreen> createState() => _SafetyCenterScreenState();
}

class _SafetyCenterScreenState extends ConsumerState<SafetyCenterScreen> {
  // ── Global lockdown state ────────────────────────────────────────────────
  final _reasonController = TextEditingController();
  bool _isProcessing = false;

  // ── Granular venue lockdown state ────────────────────────────────────────
  String? _selectedVenueId;
  bool _isVenueProcessing = false;

  // ── God Mode — Identity Trace state ─────────────────────────────────────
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

  // ============================================================
  // Global Lockdown Actions
  // ============================================================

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
              backgroundColor:
                  activating ? colorScheme.error : AppColors.success,
            ),
            child: Text(activating ? 'ACTIVATE' : 'Deactivate'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Venue Lockdown Actions
  // ============================================================

  Future<void> _lockdownVenue(VenueModel venue) async {
    setState(() => _isVenueProcessing = true);
    try {
      await ref.read(lockdownVenueProvider)(venue.id, venue.displayName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.construction_rounded, color: AppColors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '"${venue.displayName}" placed under maintenance lockdown.',
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to lock down venue: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isVenueProcessing = false);
    }
  }

  Future<void> _unlockVenue(VenueModel venue) async {
    setState(() => _isVenueProcessing = true);
    try {
      await ref.read(unlockVenueProvider)(venue.id, venue.displayName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text('"${venue.displayName}" restored to active status.'),
              ),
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
          content: Text('Failed to unlock venue: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isVenueProcessing = false);
    }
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

  // ============================================================
  // Build
  // ============================================================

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
            'Global Kill-Switch & Granular Facility Lockdown',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),

          const SizedBox(height: 28),

          // ── Global Status Card ───────────────────────
          _buildStatusCard(context, status),

          const SizedBox(height: 24),

          // ── Global Toggle Control ────────────────────
          if (status.isEmergency)
            _buildDeactivateSection(context)
          else
            _buildActivateSection(context),

          const SizedBox(height: 32),

          // ── Granular Venue Lockdown ──────────────────
          _buildGranularLockdownSection(context),

          const SizedBox(height: 32),

          // ── God Mode — Identity Trace ─────────────
          _buildGodModeSection(context),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ============================================================
  // Global Lockdown Widgets
  // ============================================================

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
  // Granular Venue Lockdown Section
  // ============================================================

  Widget _buildGranularLockdownSection(BuildContext context) {
    final venuesAsync = ref.watch(allVenuesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            const Icon(
              Icons.domain_disabled_rounded,
              size: 20,
              color: AppColors.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Granular Facility Lockdown',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Text(
                          'FR 1.2b',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.warning,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Target specific venues for maintenance without a global emergency.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        venuesAsync.when(
          loading: () => Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          error: (e, _) => Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              'Failed to load venues: $e',
              style: const TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ),
          data: (venues) {
            final locked =
                venues.where((v) => !v.isAvailable).toList();
            // Re-derive selected venue from fresh list on each rebuild.
            final selectedVenue = _selectedVenueId == null
                ? null
                : venues.cast<VenueModel?>().firstWhere(
                    (v) => v?.id == _selectedVenueId,
                    orElse: () => null,
                  );
            final isSelectedLocked =
                selectedVenue != null && !selectedVenue.isAvailable;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Control card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedVenueId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Select venue',
                          prefixIcon: const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          filled: true,
                          fillColor:
                              Theme.of(context).colorScheme.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                        hint: const Text('Choose a venue...'),
                        items: venues.map((v) {
                          return DropdownMenuItem<String>(
                            value: v.id,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    v.displayName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: v.isAvailable
                                        ? AppColors.success
                                            .withValues(alpha: 0.12)
                                        : AppColors.warning
                                            .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    v.isAvailable ? 'ONLINE' : 'LOCKED',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: v.isAvailable
                                          ? AppColors.success
                                          : AppColors.warning,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (id) =>
                            setState(() => _selectedVenueId = id),
                      ),

                      // Selected venue status indicator
                      if (selectedVenue != null) ...[
                        const SizedBox(height: 14),
                        _buildVenueStatusIndicator(
                          selectedVenue,
                          isSelectedLocked,
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: (selectedVenue == null ||
                                      isSelectedLocked ||
                                      _isVenueProcessing)
                                  ? null
                                  : () => _lockdownVenue(selectedVenue),
                              icon: _isVenueProcessing
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 18,
                                    ),
                              label: const Text(
                                'LOCK DOWN',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.warning,
                                foregroundColor: AppColors.white,
                                disabledBackgroundColor:
                                    AppColors.warning.withValues(alpha: 0.3),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: (selectedVenue == null ||
                                      !isSelectedLocked ||
                                      _isVenueProcessing)
                                  ? null
                                  : () => _unlockVenue(selectedVenue),
                              icon: const Icon(
                                Icons.lock_open_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Unlock Venue',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.success,
                                side: BorderSide(
                                  color: selectedVenue != null &&
                                          isSelectedLocked
                                      ? AppColors.success
                                      : AppColors.success
                                          .withValues(alpha: 0.3),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Active lockdowns list
                if (locked.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _buildActiveLockdownsList(context, locked),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildVenueStatusIndicator(VenueModel venue, bool isLocked) {
    final color = isLocked ? AppColors.warning : AppColors.success;
    final icon = isLocked
        ? Icons.construction_rounded
        : Icons.check_circle_outline_rounded;
    final label =
        isLocked ? 'Under Maintenance/Lockdown' : 'Active & Available';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              venue.displayName,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveLockdownsList(
    BuildContext context,
    List<VenueModel> locked,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 14,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Active Lockdowns',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: AppColors.warning,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '${locked.length}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...locked.map((venue) => _buildLockedVenueRow(context, venue)),
      ],
    );
  }

  Widget _buildLockedVenueRow(BuildContext context, VenueModel venue) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.construction_rounded,
              color: AppColors.warning,
              size: 16,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  venue.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (venue.locationInfo.isNotEmpty)
                  Text(
                    venue.locationInfo,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: _isVenueProcessing
                ? null
                : () => _unlockVenue(venue),
            icon: const Icon(Icons.lock_open_rounded, size: 15),
            label: const Text(
              'Unlock',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.success,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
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
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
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
          Divider(height: 1, color: _kRevealText.withValues(alpha: 0.12)),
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

  // ============================================================
  // Helpers
  // ============================================================

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
