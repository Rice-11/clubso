/// Club Registry Screen — Admin Dashboard.
///
/// Full data table view for admin to manage all clubs.
/// FR 2.0: Club Registry & Directory.
/// FR 2.1: Club Creation & Approval Flow.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/features/admin/club_registry/screens/club_detail_modal.dart';
import 'package:clubso/features/admin/club_registry/services/club_management_service.dart';
import 'package:clubso/features/mobile/club/providers/providers.dart';
import '../widgets/club_status_change_dialog.dart';
import '../widgets/club_table_chips.dart';
import '../widgets/edit_club_dialog.dart';
import '../widgets/register_club_dialog.dart';

/// Sort options for the Club Registry table.
enum _SortOption {
  nameAsc('Name (A–Z)'),
  nameDesc('Name (Z–A)'),
  newest('Newest First'),
  oldest('Oldest First'),
  category('Category'),
  status('Status');

  final String label;
  const _SortOption(this.label);
}

/// Admin Club Registry management screen with a data table.
///
/// - All admins see the club list (read-only view).
/// - Super Admins see the "Register New Club" button.
class ClubRegistryScreen extends ConsumerStatefulWidget {
  const ClubRegistryScreen({super.key});

  @override
  ConsumerState<ClubRegistryScreen> createState() => _ClubRegistryScreenState();
}

class _ClubRegistryScreenState extends ConsumerState<ClubRegistryScreen> {
  final _searchController = TextEditingController();
  _SortOption _sortOption = _SortOption.nameAsc;
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  /// Applies search filter and sort to the raw club list.
  List<ClubModel> _applyFilterAndSort(List<ClubModel> clubs) {
    final query = _searchController.text.trim().toLowerCase();

    // Filter by search
    var result = query.isEmpty
        ? clubs
        : clubs
              .where(
                (c) =>
                    c.name.toLowerCase().contains(query) ||
                    c.category.toLowerCase().contains(query) ||
                    (c.facultyId?.toLowerCase().contains(query) ?? false),
              )
              .toList();

    // Sort
    result = List.from(result);
    switch (_sortOption) {
      case _SortOption.nameAsc:
        result.sort((a, b) => a.name.compareTo(b.name));
      case _SortOption.nameDesc:
        result.sort((a, b) => b.name.compareTo(a.name));
      case _SortOption.newest:
        result.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });
      case _SortOption.oldest:
        result.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return a.createdAt!.compareTo(b.createdAt!);
        });
      case _SortOption.category:
        result.sort((a, b) => a.category.compareTo(b.category));
      case _SortOption.status:
        result.sort((a, b) => a.status.compareTo(b.status));
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final clubsAsync = ref.watch(adminClubListProvider);
    final profileAsync = ref.watch(adminProfileProvider);
    final theme = Theme.of(context);

    // Derive Super Admin flag safely
    final isSuperAdmin = profileAsync.when(
      data: (p) => p?.isSuperAdmin ?? false,
      loading: () => false,
      error: (_, _) => false,
    );

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────
          Row(
            children: [
              Icon(
                Icons.groups_rounded,
                size: 28,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Text(
                'Club Registry',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),

              // Refresh button (all admins)
              FilledButton.tonalIcon(
                onPressed: () => ref.invalidate(adminClubListProvider),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
              ),

              // ── RBAC: Super Admin only ──────────────
              if (isSuperAdmin) ...[
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => _showRegisterDialog(context, ref),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Register New Club'),
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // ── Search & Sort bar ─────────────────────
          Row(
            children: [
              // Search field
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) {
                    _searchDebounce?.cancel();
                    _searchDebounce = Timer(
                      const Duration(milliseconds: 300),
                      () => setState(() {}),
                    );
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by name, category or faculty...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceDark,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(50)),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(50)),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(50)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Sort dropdown
              DropdownButtonHideUnderline(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sort_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      DropdownButton<_SortOption>(
                        value: _sortOption,
                        isDense: true,
                        items: _SortOption.values
                            .map(
                              (o) => DropdownMenuItem(
                                value: o,
                                child: Text(
                                  o.label,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _sortOption = v);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Data Table ────────────────────────────
          Expanded(
            child: clubsAsync.when(
              data: (clubs) {
                final displayed = _applyFilterAndSort(clubs);

                if (clubs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.groups_outlined,
                          size: 64,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.3,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No clubs registered yet',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  );
                }

                // No results after filtering
                if (displayed.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 56,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No clubs match "${_searchController.text}"',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          child: const Text('Clear search'),
                        ),
                      ],
                    ),
                  );
                }

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: SizedBox(
                      width: double.infinity,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          theme.colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        columnSpacing: 24,
                        columns: const [
                          DataColumn(label: Text('Name')),
                          DataColumn(label: Text('Category')),
                          DataColumn(label: Text('Faculty')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Members')),
                          DataColumn(label: Text('Created')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: displayed
                            .map((club) => _buildRow(club, theme, isSuperAdmin))
                            .toList(),
                      ),
                    ),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text('Failed to load clubs: $err'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => ref.invalidate(adminClubListProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  DataRow _buildRow(ClubModel club, ThemeData theme, bool isSuperAdmin) {
    return DataRow(
      cells: [
        DataCell(
          Text(club.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataCell(CategoryChip(category: club.category)),
        DataCell(Text(club.facultyId ?? '—')),
        DataCell(StatusChip(status: club.status)),
        DataCell(
          Text(
            club.memberCount?.toString() ?? '—',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        DataCell(
          Text(
            club.createdAt != null
                ? DateFormat('dd MMM yyyy').format(club.createdAt!)
                : '—',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontSize: 13,
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // View button (all admins)
              OutlinedButton.icon(
                onPressed: () => _showClubDetail(context, club),
                icon: const Icon(Icons.info_outlined, size: 15),
                label: const Text(
                  'View',
                  style: TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              // Edit + deactivate/dissolve (super admin only)
              if (isSuperAdmin) ...[
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  onPressed: () => _showEditDialog(context, club),
                  icon: const Icon(Icons.edit_rounded, size: 15),
                  label: const Text(
                    'Edit',
                    style: TextStyle(fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                    // Reactivate — only when the club is inactive
                    if (club.status == ClubStatus.inactive.value) ...[
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Reactivate',
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child: OutlinedButton(
                            onPressed: () =>
                                _confirmReactivate(context, club),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: AppColors.success,
                              side: BorderSide(
                                color: AppColors.success
                                    .withValues(alpha: 0.45),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Icon(
                              Icons.play_circle_outline_rounded,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                    // Deactivate — only when the club is still operable
                    if (club.status != ClubStatus.inactive.value &&
                        club.status != ClubStatus.dissolved.value) ...[
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Deactivate',
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child: OutlinedButton(
                            onPressed: () =>
                                _confirmDeactivate(context, club),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: AppColors.warning,
                              side: BorderSide(
                                color: AppColors.warning
                                    .withValues(alpha: 0.45),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Icon(
                              Icons.pause_circle_outline_rounded,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                    // Dissolve — available for any non-dissolved club
                    if (club.status != ClubStatus.dissolved.value) ...[
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Dissolve',
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child: OutlinedButton(
                            onPressed: () =>
                                _confirmDissolve(context, club),
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: AppColors.danger,
                              side: BorderSide(
                                color: AppColors.danger
                                    .withValues(alpha: 0.45),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Icon(
                              Icons.block_rounded,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Shows a confirmation dialog and deactivates the club on confirmation.
  Future<void> _confirmDeactivate(BuildContext context, ClubModel club) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ClubStatusChangeDialog(
        clubName: club.name,
        action: 'Deactivate',
        description:
            'The club will be temporarily suspended from venue bookings '
            'and new applications. You can restore it at any time via Edit.',
        confirmColor: AppColors.warning,
        confirmIcon: Icons.pause_circle_outline_rounded,
        isDangerous: false,
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(clubManagementServiceProvider)
          .deactivateClub(club.id, club.name);
      ref.invalidate(adminClubListProvider);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('"${club.name}" has been deactivated.'),
            backgroundColor: AppColors.warning,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  /// Shows a confirmation dialog and reactivates an inactive club.
  Future<void> _confirmReactivate(BuildContext context, ClubModel club) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ClubStatusChangeDialog(
        clubName: club.name,
        action: 'Reactivate',
        description:
            'The club will be restored to active status, allowing venue '
            'bookings and new applications again.',
        confirmColor: AppColors.success,
        confirmIcon: Icons.play_circle_outline_rounded,
        isDangerous: false,
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(clubManagementServiceProvider)
          .restoreClub(club.id, club.name);
      ref.invalidate(adminClubListProvider);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('"${club.name}" has been reactivated.'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  /// Shows a confirmation dialog and dissolves the club on confirmation.
  Future<void> _confirmDissolve(BuildContext context, ClubModel club) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ClubStatusChangeDialog(
        clubName: club.name,
        action: 'Dissolve',
        description:
            'This permanently marks the club as dissolved. Active memberships '
            'will be frozen and the club will no longer appear in student searches.',
        confirmColor: AppColors.danger,
        confirmIcon: Icons.block_rounded,
        isDangerous: true,
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(clubManagementServiceProvider)
          .dissolveClub(club.id, club.name);
      ref.invalidate(adminClubListProvider);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('"${club.name}" has been dissolved.'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  /// Show the Register Club modal dialog.
  void _showRegisterDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => RegisterClubDialog(parentRef: ref),
    );
  }

  /// Show the Edit Club modal dialog for an existing club.
  void _showEditDialog(BuildContext context, ClubModel club) {
    showDialog(
      context: context,
      builder: (ctx) => EditClubDialog(club: club, parentRef: ref),
    );
  }

  /// Show the Club Detail modal with members, events, documents.
  void _showClubDetail(BuildContext context, ClubModel club) {
    showDialog(
      context: context,
      builder: (ctx) => ClubDetailModal(clubId: club.id),
    );
  }
}
