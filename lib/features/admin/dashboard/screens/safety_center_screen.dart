/// Safety Center Screen — Global Kill-Switch + Granular Facility Lockdown.
///
/// Admin dashboard screen for managing emergency lockdowns (campus-wide and
/// per-venue). Only accessible to Super Admin role.
///
/// NOTE: "God Mode" (Identity Trace) has been migrated to the
/// LiveCampusFeedScreen as a per-post action. See ModeratorPostCard.
library;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/governance_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../mobile/event/models/venue_model.dart';
import '../providers/governance_providers.dart';
import '../providers/venue_lockdown_providers.dart';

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

  @override
  void dispose() {
    _reasonController.dispose();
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
      final service = await ref.read(adminGovernanceServiceProvider.future);
      await service.activateEmergency(reason);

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
      final service = await ref.read(adminGovernanceServiceProvider.future);
      await service.deactivateEmergency();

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
                child: Text(
                  '"${venue.displayName}" restored to active status.',
                ),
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
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final asyncStatus = ref.watch(adminSystemStatusProvider);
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
            'Global kill-switch and granular facility lockdown',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),

          const SizedBox(height: 24),

          // ── Global Status Card ───────────────────────
          _buildStatusCard(context, status),

          const SizedBox(height: 20),

          // ── Global Toggle Control ────────────────────
          if (status.isEmergency)
            _buildDeactivateSection(context)
          else
            _buildActivateSection(context),

          const SizedBox(height: 28),

          // ── Granular Venue Lockdown ──────────────────
          _buildGranularLockdownSection(context),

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
    final accent = isActive ? AppColors.danger : AppColors.success;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(
        context,
        borderColor: accent.withValues(alpha: 0.28),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isActive ? Icons.emergency : Icons.verified_user_rounded,
              color: accent,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isActive ? 'EMERGENCY ACTIVE' : 'SYSTEM NORMAL',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: accent,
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
                  const SizedBox(height: 6),
                  Text(
                    'Reason: ${status.reason}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.danger.withValues(alpha: 0.9),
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
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(
        context,
        borderColor: AppColors.danger.withValues(alpha: 0.2),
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
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Emergency reason',
              hintText: 'Describe the emergency context and immediate impact',
              prefixIcon: Icon(Icons.report_problem_outlined, size: 20),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          // Gate: button only enables when reason has ≥ 10 characters.
          // This creates deliberate friction for an irreversible action.
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _reasonController,
            builder: (context, value, _) {
              final ready = value.text.trim().length >= 10;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!ready && value.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${10 - value.text.trim().length} more character(s) required to unlock',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.65),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: (_isProcessing || !ready)
                          ? null
                          : _activateEmergency,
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
                        _isProcessing
                            ? 'PROCESSING...'
                            : 'ACTIVATE EMERGENCY LOCKDOWN',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.white,
                        disabledBackgroundColor: AppColors.danger.withValues(
                          alpha: 0.35,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDeactivateSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _panelDecoration(
        context,
        borderColor: AppColors.success.withValues(alpha: 0.25),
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
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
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
                        child: Text(
                          'FR 1.2b',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.warning,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Target specific venues for maintenance without a global emergency.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.55),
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
            decoration: _panelDecoration(context),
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
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
            ),
          ),
          data: (venues) {
            final locked = venues.where((v) => !v.isAvailable).toList();
            final selectedVenue = _selectedVenueId == null
                ? null
                : venues.firstWhereOrNull((v) => v.id == _selectedVenueId);
            final isSelectedLocked =
                selectedVenue != null && !selectedVenue.isAvailable;

            final controlsPanel = Container(
              padding: const EdgeInsets.all(20),
              decoration: _panelDecoration(
                context,
                borderColor: AppColors.warning.withValues(alpha: 0.25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _selectedVenueId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select venue',
                      hintText: 'Choose a venue...',
                      prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                    ),
                    dropdownColor: Theme.of(context).colorScheme.surface,
                    items: venues.map((v) {
                      return DropdownMenuItem<String>(
                        value: v.id,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                v.displayName,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium,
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
                                    ? AppColors.success.withValues(alpha: 0.12)
                                    : AppColors.warning.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                v.isAvailable ? 'ONLINE' : 'LOCKED',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: v.isAvailable
                                          ? AppColors.success
                                          : AppColors.warning,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (id) => setState(() => _selectedVenueId = id),
                  ),

                  if (selectedVenue != null) ...[
                    const SizedBox(height: 14),
                    _buildVenueStatusIndicator(selectedVenue, isSelectedLocked),
                  ],

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              (selectedVenue == null ||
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
                                    color: AppColors.black,
                                  ),
                                )
                              : const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            'Lock down',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.warning,
                            foregroundColor: AppColors.black,
                            disabledBackgroundColor: AppColors.warning
                                .withValues(alpha: 0.3),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              (selectedVenue == null ||
                                  !isSelectedLocked ||
                                  _isVenueProcessing)
                              ? null
                              : () => _unlockVenue(selectedVenue),
                          icon: const Icon(Icons.lock_open_rounded, size: 18),
                          label: Text(
                            'Unlock venue',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.success,
                            side: BorderSide(
                              color: selectedVenue != null && isSelectedLocked
                                  ? AppColors.success
                                  : AppColors.success.withValues(alpha: 0.3),
                            ),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );

            return LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 920;
                if (isCompact) {
                  return Column(
                    children: [
                      controlsPanel,
                      const SizedBox(height: 16),
                      _buildLockedVenuesPanel(context, locked),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: controlsPanel),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 2,
                      child: _buildLockedVenuesPanel(context, locked),
                    ),
                  ],
                );
              },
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
    final label = isLocked
        ? 'Under Maintenance/Lockdown'
        : 'Active & Available';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              venue.displayName,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedVenuesPanel(
    BuildContext context,
    List<VenueModel> locked,
  ) {
    if (locked.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _panelDecoration(
          context,
          borderColor: Theme.of(
            context,
          ).colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_open_rounded,
              size: 36,
              color: AppColors.success.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 10),
            Text(
              'No venues locked',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'All facilities are currently available.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _panelDecoration(
        context,
        borderColor: AppColors.warning.withValues(alpha: 0.25),
      ),
      child: _buildActiveLockdownsList(context, locked),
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
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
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
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (venue.locationInfo.isNotEmpty)
                  Text(
                    venue.locationInfo,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: _isVenueProcessing ? null : () => _unlockVenue(venue),
            icon: const Icon(Icons.lock_open_rounded, size: 15),
            label: Text(
              'Unlock',
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.success,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Helpers
  // ============================================================

  BoxDecoration _panelDecoration(
    BuildContext context, {
    Color? borderColor,
    Color? backgroundColor,
  }) {
    return BoxDecoration(
      color: backgroundColor ?? Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color:
            borderColor ??
            Theme.of(
              context,
            ).colorScheme.outlineVariant.withValues(alpha: 0.35),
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
