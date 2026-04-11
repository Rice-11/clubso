/// Club Registry Screen — Admin Dashboard.
///
/// Full data table view for admin to manage all clubs.
/// FR 2.0: Club Registry & Directory.
/// FR 2.1: Club Creation & Approval Flow.
library;

import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/services/app_messenger_service.dart';
import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/features/admin/club_registry/providers/providers.dart';
import 'package:clubso/features/admin/club_registry/screens/club_detail_modal.dart';
import 'package:clubso/features/admin/club_registry/services/club_management_service.dart';
import '../widgets/club_status_change_dialog.dart';
import '../widgets/club_table_chips.dart';
import '../widgets/edit_club_dialog.dart';
import '../widgets/governance_action_dialog.dart';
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
  static const _kSearchDebounce = Duration(milliseconds: 300);
  static const _kDefaultPageSize = 20;
  static const List<int> _kPageSizeOptions = [10, 20, 50];
  static const double _kMaxContentWidth = 1360;
  static const Set<String> _restorableStatuses = {
    'inactive',
    'ghost',
    'suspended',
  };

  final _searchController = TextEditingController();
  _SortOption _sortOption = _SortOption.nameAsc;
  int _pageIndex = 0;
  int _pageSize = _kDefaultPageSize;
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  AdminClubRegistrySort _toServerSort(_SortOption option) {
    return switch (option) {
      _SortOption.nameAsc => AdminClubRegistrySort.nameAsc,
      _SortOption.nameDesc => AdminClubRegistrySort.nameDesc,
      _SortOption.newest => AdminClubRegistrySort.newest,
      _SortOption.oldest => AdminClubRegistrySort.oldest,
      _SortOption.category => AdminClubRegistrySort.category,
      _SortOption.status => AdminClubRegistrySort.status,
    };
  }

  AdminClubRegistryQuery _buildQuery() {
    return AdminClubRegistryQuery(
      pageIndex: _pageIndex,
      pageSize: _pageSize,
      searchQuery: _searchController.text.trim(),
      sort: _toServerSort(_sortOption),
    );
  }

  void _refreshVisibleData([AdminClubRegistryQuery? query]) {
    final effectiveQuery = query ?? _buildQuery();
    ref.invalidate(adminClubRegistryPageProvider(effectiveQuery));
    ref.invalidate(adminClubListProvider);
  }

  void _setPage(int nextPageIndex) {
    if (!mounted || nextPageIndex < 0) return;
    setState(() => _pageIndex = nextPageIndex);
  }

  // ── Page range computation for pagination ──────────────────────────────────

  /// Returns a list of page indices (0-indexed) with `null` as ellipsis markers.
  List<int?> _computePageWindow(int currentPage, int totalPages) {
    if (totalPages <= 7) {
      return List<int?>.generate(totalPages, (i) => i);
    }

    const int window = 2;
    final Set<int> visible = {
      0,
      totalPages - 1,
      currentPage,
      ...List.generate(
        window * 2 + 1,
        (i) => currentPage - window + i,
      ).where((p) => p >= 0 && p < totalPages),
    };

    final sorted = visible.toList()..sort();
    final List<int?> result = [];
    for (int i = 0; i < sorted.length; i++) {
      if (i > 0 && sorted[i] - sorted[i - 1] > 1) {
        result.add(null); // ellipsis
      }
      result.add(sorted[i]);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final registryQuery = _buildQuery();
    final clubsPageAsync = ref.watch(
      adminClubRegistryPageProvider(registryQuery),
    );
    final profileAsync = ref.watch(adminProfileProvider);
    final cs = Theme.of(context).colorScheme;

    final isSuperAdmin = profileAsync.when(
      data: (p) => p?.isSuperAdmin ?? false,
      loading: () => false,
      error: (_, _) => false,
    );

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Page header ───────────────────────────────────────────────
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.brand.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.groups_rounded,
                      size: 18,
                      color: AppColors.brand,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Club Registry',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                      Text(
                        'Manage and monitor all registered clubs',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Refresh
                  OutlinedButton.icon(
                    onPressed: () => _refreshVisibleData(registryQuery),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Refresh'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cs.onSurface,
                      side: BorderSide(color: cs.outlineVariant),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  // Register (Super Admin only)
                  if (isSuperAdmin) ...[
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: () => _showRegisterDialog(context, ref),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Register Club'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: AppColors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 20),
              Divider(height: 1, color: cs.outlineVariant),
              const SizedBox(height: 16),

              // ── Search & Sort bar ─────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) {
                        _searchDebounce?.cancel();
                        _searchDebounce = Timer(_kSearchDebounce, () {
                          if (!mounted) return;
                          setState(() => _pageIndex = 0);
                        });
                      },
                      style: TextStyle(fontSize: 14, color: cs.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Search by name, category or faculty…',
                        hintStyle: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: cs.onSurfaceVariant,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _pageIndex = 0);
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: cs.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: cs.outlineVariant),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppColors.brand,
                            width: 1.5,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: cs.outlineVariant),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Sort dropdown
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      border: Border.all(color: cs.outlineVariant),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sort_rounded,
                          size: 16,
                          color: cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        DropdownButtonHideUnderline(
                          child: DropdownButton<_SortOption>(
                            value: _sortOption,
                            isDense: true,
                            style: TextStyle(fontSize: 13, color: cs.onSurface),
                            items: _SortOption.values
                                .map(
                                  (o) => DropdownMenuItem(
                                    value: o,
                                    child: Text(o.label),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                _sortOption = v;
                                _pageIndex = 0;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Data Table ────────────────────────────────────────────────
              Expanded(
                child: clubsPageAsync.when(
                  data: (page) {
                    final displayed = page.clubs;
                    final hasQuery = _searchController.text.trim().isNotEmpty;

                    if (page.totalCount == 0 && !hasQuery) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.groups_outlined,
                              size: 56,
                              color: cs.onSurface.withValues(alpha: 0.25),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No clubs registered yet',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurface,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (page.totalCount == 0) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: cs.onSurface.withValues(alpha: 0.25),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No clubs match "${_searchController.text}"',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _pageIndex = 0);
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.brand,
                              ),
                              child: const Text('Clear search'),
                            ),
                          ],
                        ),
                      );
                    }

                    if (displayed.isEmpty && page.pageIndex > 0) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _setPage(page.pageIndex - 1);
                      });
                      return const Center(child: CircularProgressIndicator());
                    }

                    final showingStart = page.pageIndex * page.pageSize + 1;
                    final showingEnd = showingStart + displayed.length - 1;
                    final canGoPrevious = page.pageIndex > 0;
                    final canGoNext =
                        (page.pageIndex + 1) * page.pageSize < page.totalCount;
                    final totalPages = max(
                      1,
                      (page.totalCount + _pageSize - 1) ~/ _pageSize,
                    );

                    return Column(
                      children: [
                        Expanded(
                          child: Card(
                            elevation: 0,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: cs.outlineVariant),
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final minTableWidth =
                                    constraints.maxWidth < 1180
                                    ? 1180.0
                                    : constraints.maxWidth;

                                return Scrollbar(
                                  child: SingleChildScrollView(
                                    // vertical — lets rows scroll within the bounded Card height
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: SizedBox(
                                        width: minTableWidth,
                                        child: DataTable(
                                          headingRowColor:
                                              WidgetStateProperty.all(
                                                AppColors.brand.withValues(
                                                  alpha: 0.05,
                                                ),
                                              ),
                                          headingTextStyle: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: cs.onSurfaceVariant,
                                            letterSpacing: 0.3,
                                          ),
                                          columnSpacing: 24,
                                          dividerThickness: 1,
                                          columns: const [
                                            DataColumn(label: Text('NAME')),
                                            DataColumn(label: Text('CATEGORY')),
                                            DataColumn(label: Text('FACULTY')),
                                            DataColumn(label: Text('STATUS')),
                                            DataColumn(label: Text('MEMBERS')),
                                            DataColumn(label: Text('CREATED')),
                                            DataColumn(label: Text('ACTIONS')),
                                          ],
                                          rows: displayed
                                              .map(
                                                (club) => _buildRow(
                                                  club,
                                                  cs,
                                                  isSuperAdmin,
                                                ),
                                              )
                                              .toList(),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // ── Pagination bar ──────────────────────────────────
                        _PaginationBar(
                          showingStart: showingStart,
                          showingEnd: showingEnd,
                          totalCount: page.totalCount,
                          currentPage: page.pageIndex,
                          totalPages: totalPages,
                          pageSize: _pageSize,
                          pageSizeOptions: _kPageSizeOptions,
                          canGoPrevious: canGoPrevious,
                          canGoNext: canGoNext,
                          pageWindow: _computePageWindow(
                            page.pageIndex,
                            totalPages,
                          ),
                          onPrevious: () => _setPage(_pageIndex - 1),
                          onNext: () => _setPage(_pageIndex + 1),
                          onPageTap: _setPage,
                          onPageSizeChanged: (nextSize) {
                            if (nextSize == _pageSize) return;
                            setState(() {
                              _pageSize = nextSize;
                              _pageIndex = 0;
                            });
                          },
                          cs: cs,
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.brand,
                      strokeWidth: 2,
                    ),
                  ),
                  error: (err, _) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 48,
                          color: cs.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Failed to load clubs',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          err.toString(),
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () => _refreshVisibleData(registryQuery),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: cs.outlineVariant),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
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

  DataRow _buildRow(ClubModel club, ColorScheme cs, bool isSuperAdmin) {
    return DataRow(
      cells: [
        DataCell(
          Text(
            club.name,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: cs.onSurface,
            ),
          ),
        ),
        DataCell(CategoryChip(category: club.category)),
        DataCell(
          Text(
            club.facultyId ?? '—',
            style: TextStyle(fontSize: 13, color: cs.onSurface),
          ),
        ),
        DataCell(StatusChip(status: club.status)),
        DataCell(
          Text(
            club.memberCount?.toString() ?? '—',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
        ),
        DataCell(
          Text(
            club.createdAt != null
                ? DateFormat('dd MMM yyyy').format(club.createdAt!)
                : '—',
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // View (all admins)
              _RowButton(
                label: 'View',
                icon: Icons.open_in_new_rounded,
                cs: cs,
                onPressed: () => _showClubDetail(context, club),
              ),
              if (isSuperAdmin) ...[
                const SizedBox(width: 6),
                _RowButton(
                  label: 'Edit',
                  icon: Icons.edit_rounded,
                  cs: cs,
                  onPressed: () => _showEditDialog(context, club),
                ),
                if (_restorableStatuses.contains(club.status)) ...[
                  const SizedBox(width: 6),
                  _IconRowButton(
                    icon: Icons.play_circle_outline_rounded,
                    tooltip: 'Restore',
                    color: AppColors.success,
                    onPressed: () => _confirmReactivate(context, club),
                  ),
                ],
                if (club.status != ClubStatus.inactive.value &&
                    club.status != ClubStatus.dissolved.value) ...[
                  const SizedBox(width: 6),
                  _IconRowButton(
                    icon: Icons.pause_circle_outline_rounded,
                    tooltip: 'Deactivate',
                    color: AppColors.warning,
                    onPressed: () => _confirmDeactivate(context, club),
                  ),
                ],
                if (club.status != ClubStatus.dissolved.value) ...[
                  const SizedBox(width: 6),
                  _IconRowButton(
                    icon: Icons.block_rounded,
                    tooltip: 'Dissolve',
                    color: AppColors.danger,
                    onPressed: () => _confirmDissolve(context, club),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ── Action handlers ─────────────────────────────────────────────────────────

  Future<void> _confirmDeactivate(BuildContext context, ClubModel club) async {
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
      _refreshVisibleData();
      if (!mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text('"${club.name}" deactivated.'),
          backgroundColor: AppColors.info,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _confirmReactivate(BuildContext context, ClubModel club) async {
    final input = await showGovernanceReasonDeadlineDialog(
      context: context,
      clubName: club.name,
      title: 'Restore club',
      subtitle:
          'Provide a clear reason and a recovery deadline before restoring '
          'this club to active status.',
      confirmLabel: 'Restore',
      confirmColor: AppColors.success,
      reasonLabel: 'Restore reason',
      deadlineLabel: 'Recovery deadline',
    );
    if (input == null || !mounted) return;
    try {
      await ref
          .read(clubManagementServiceProvider)
          .restoreClub(
            clubId: club.id,
            clubName: club.name,
            restoreReason: input.reason,
            recoveryDeadline: input.recoveryDeadline,
          );
      _refreshVisibleData();
      if (!mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text('"${club.name}" restored to active.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _confirmDissolve(BuildContext context, ClubModel club) async {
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
      _refreshVisibleData();
      if (!mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text('"${club.name}" dissolved.'),
          backgroundColor: AppColors.info,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppMessengerService.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _showRegisterDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => RegisterClubDialog(parentRef: ref),
    );
  }

  void _showEditDialog(BuildContext context, ClubModel club) {
    showDialog(
      context: context,
      builder: (ctx) => EditClubDialog(club: club, parentRef: ref),
    );
  }

  void _showClubDetail(BuildContext context, ClubModel club) {
    showDialog(
      context: context,
      builder: (ctx) => ClubDetailModal(clubId: club.id),
    );
  }
}

// ── Row action buttons ────────────────────────────────────────────────────────

class _RowButton extends StatelessWidget {
  const _RowButton({
    required this.label,
    required this.icon,
    required this.cs,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final ColorScheme cs;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 13),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: OutlinedButton.styleFrom(
        foregroundColor: cs.onSurface,
        side: BorderSide(color: cs.outlineVariant),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class _IconRowButton extends StatelessWidget {
  const _IconRowButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 30,
        height: 30,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: color,
            side: BorderSide(color: color.withValues(alpha: 0.4)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Icon(icon, size: 15),
        ),
      ),
    );
  }
}

// ── Pagination bar ────────────────────────────────────────────────────────────

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.showingStart,
    required this.showingEnd,
    required this.totalCount,
    required this.currentPage,
    required this.totalPages,
    required this.pageSize,
    required this.pageSizeOptions,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.pageWindow,
    required this.onPrevious,
    required this.onNext,
    required this.onPageTap,
    required this.onPageSizeChanged,
    required this.cs,
  });

  final int showingStart;
  final int showingEnd;
  final int totalCount;
  final int currentPage;
  final int totalPages;
  final int pageSize;
  final List<int> pageSizeOptions;
  final bool canGoPrevious;
  final bool canGoNext;
  final List<int?> pageWindow; // null = ellipsis
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<int> onPageTap;
  final ValueChanged<int> onPageSizeChanged;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          // Rows per page
          Text(
            'Rows:',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
          const SizedBox(width: 6),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: pageSize,
              isDense: true,
              style: TextStyle(fontSize: 12, color: cs.onSurface),
              items: pageSizeOptions
                  .map(
                    (s) => DropdownMenuItem<int>(value: s, child: Text('$s')),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) onPageSizeChanged(v);
              },
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '$showingStart–$showingEnd of $totalCount',
            style: TextStyle(
              fontSize: 12,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),

          // Previous button
          _NavButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Previous page',
            enabled: canGoPrevious,
            onTap: onPrevious,
            cs: cs,
          ),

          const SizedBox(width: 4),

          // Page number buttons
          ...pageWindow.map((p) {
            if (p == null) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '…',
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                ),
              );
            }
            final isActive = p == currentPage;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _PageButton(
                page: p,
                isActive: isActive,
                onTap: () => onPageTap(p),
                cs: cs,
              ),
            );
          }),

          const SizedBox(width: 4),

          // Next button
          _NavButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next page',
            enabled: canGoNext,
            onTap: onNext,
            cs: cs,
          ),
        ],
      ),
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.page,
    required this.isActive,
    required this.onTap,
    required this.cs,
  });

  final int page;
  final bool isActive;
  final VoidCallback onTap;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: isActive ? AppColors.brand : Colors.transparent,
          foregroundColor: isActive ? AppColors.black : cs.onSurface,
          padding: EdgeInsets.zero,
          minimumSize: const Size(32, 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: isActive
                ? BorderSide.none
                : BorderSide(color: cs.outlineVariant),
          ),
          textStyle: TextStyle(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        child: Text('${page + 1}'),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    required this.cs,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 32,
        height: 32,
        child: OutlinedButton(
          onPressed: enabled ? onTap : null,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: cs.onSurface,
            disabledForegroundColor: cs.onSurface.withValues(alpha: 0.3),
            side: BorderSide(
              color: enabled
                  ? cs.outlineVariant
                  : cs.outlineVariant.withValues(alpha: 0.4),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }
}
