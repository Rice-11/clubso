/// User Role Management Screen — FR 3.1.
///
/// Admin-only screen for viewing the full user directory and promoting
/// or revoking system-level roles (student / club_admin / super_admin).
///
/// Access restriction:
///   - All admins can VIEW the table.
///   - Only Super Admins can CHANGE roles.
///   - Admins cannot change their own role (self-demotion guard).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../mobile/club/providers/club_registry_providers.dart';
import '../providers/user_directory_provider.dart';
import '../widgets/assign_club_role_dialog.dart';
import '../widgets/role_change_dialog.dart';
import '../widgets/role_widgets.dart';
import '../widgets/user_directory_row.dart';

// ════════════════════════════════════════════════════════════════
// Screen
// ════════════════════════════════════════════════════════════════

/// Data table for browsing all users and managing their system roles.
class UserRoleManagementScreen extends ConsumerStatefulWidget {
  const UserRoleManagementScreen({super.key});

  @override
  ConsumerState<UserRoleManagementScreen> createState() =>
      _UserRoleManagementScreenState();
}

class _UserRoleManagementScreenState
    extends ConsumerState<UserRoleManagementScreen> {
  final _searchController = TextEditingController();
  final _tableScrollController = ScrollController();
  Timer? _debounce;

  /// Role filter: null = All
  String? _roleFilter;

  @override
  void dispose() {
    _searchController.dispose();
    _tableScrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ── Filter ──────────────────────────────────────────────────

  List<UserDirectoryEntry> _applyFilter(List<UserDirectoryEntry> all) {
    final query = _searchController.text.trim().toLowerCase();

    var result = all;

    if (_roleFilter != null) {
      result = result.where((u) => u.role == _roleFilter).toList();
    }

    if (query.isNotEmpty) {
      result = result
          .where(
            (u) =>
                u.displayName.toLowerCase().contains(query) ||
                u.email.toLowerCase().contains(query),
          )
          .toList();
    }

    return result;
  }

  // ── Role Change ─────────────────────────────────────────────

  Future<void> _confirmAndChangeRole(
    UserDirectoryEntry entry,
    String newRole,
  ) async {
    if (entry.role == newRole) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => RoleChangeDialog(entry: entry, newRole: newRole),
    );

    if (confirmed != true || !mounted) return;

    try {
      await UserDirectoryService.instance.updateUserRole(
        profileId: entry.id,
        previousRole: entry.role,
        newRole: newRole,
      );

      ref.invalidate(userDirectoryProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.white,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${entry.displayName}\'s role updated to '
                    '${roleLabel(newRole)}.',
                  ),
                ),
              ],
            ),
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
        _showErrorSnackBar(e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.error_rounded,
              color: AppColors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Club Role Assignment ─────────────────────────────────────

  void _showAssignClubRoleDialog(UserDirectoryEntry entry) {
    showDialog(
      context: context,
      builder: (ctx) => AssignClubRoleDialog(entry: entry),
    );
  }

  // ── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Scroll to top whenever the sort order changes so the user always
    // sees the beginning of the newly sorted list.
    ref.listen(userSortProvider, (_, _) {
      if (_tableScrollController.hasClients) {
        _tableScrollController.jumpTo(0);
      }
    });

    final usersAsync = ref.watch(userDirectoryProvider);
    final profileAsync = ref.watch(adminProfileProvider);
    final theme = Theme.of(context);

    final currentUserId = SupabaseService.currentUser?.id;

    final isSuperAdmin = profileAsync.when(
      data: (p) => p?.isSuperAdmin ?? false,
      loading: () => false,
      error: (_, _) => false,
    );

    // Club-role assignment is available to all admin roles, not just Super Admin.
    final isAdmin = profileAsync.when(
      data: (p) => p?.isAdmin ?? false,
      loading: () => false,
      error: (_, _) => false,
    );

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────
          _buildHeader(context, theme, isSuperAdmin, usersAsync),
          const SizedBox(height: 16),

          // ── Search + Role Filters ─────────────────────────
          _buildSearchAndFilters(theme),
          const SizedBox(height: 12),

          // ── Super Admin Only Banner ───────────────────────
          if (!isSuperAdmin) ...[
            _buildReadOnlyBanner(theme),
            const SizedBox(height: 12),
          ],

          // ── Table ─────────────────────────────────────────
          Expanded(
            child: usersAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (err, _) => _buildError(theme, err),
              data: (users) {
                final displayed = _applyFilter(users);
                if (users.isEmpty) return _buildEmpty(theme);
                if (displayed.isEmpty) return _buildNoResults(theme);

                return _buildTable(
                  context,
                  theme,
                  displayed,
                  isSuperAdmin,
                  isAdmin,
                  currentUserId,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Sub-builders ─────────────────────────────────────────────

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    bool isSuperAdmin,
    AsyncValue<List<UserDirectoryEntry>> usersAsync,
  ) {
    final count = usersAsync.value?.length;
    return Row(
      children: [
        Icon(
          Icons.manage_accounts_rounded,
          size: 28,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Access Control',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (count != null)
              Text(
                '$count user${count == 1 ? '' : 's'} registered',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
          ],
        ),
        const Spacer(),
        if (isSuperAdmin) ...[
          const SuperAdminBadge(),
          const SizedBox(width: 12),
        ],
        FilledButton.tonalIcon(
          onPressed: () => ref.invalidate(userDirectoryProvider),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Refresh'),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilters(ThemeData theme) {
    return Row(
      children: [
        // Search field
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(
                const Duration(milliseconds: 280),
                () => setState(() {}),
              );
            },
            decoration: InputDecoration(
              hintText: 'Search by name or email...',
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
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Role filter chips
        RoleFilterChip(
          label: 'All',
          selected: _roleFilter == null,
          onSelected: () => setState(() => _roleFilter = null),
        ),
        const SizedBox(width: 6),
        RoleFilterChip(
          label: 'Student',
          selected: _roleFilter == 'student',
          onSelected: () => setState(() => _roleFilter = 'student'),
          color: AppColors.brand,
        ),
        const SizedBox(width: 6),
        RoleFilterChip(
          label: 'Uni Admin',
          selected: _roleFilter == 'club_admin',
          onSelected: () => setState(() => _roleFilter = 'club_admin'),
          color: AppColors.info,
        ),
        const SizedBox(width: 6),
        RoleFilterChip(
          label: 'Super Admin',
          selected: _roleFilter == 'super_admin',
          onSelected: () => setState(() => _roleFilter = 'super_admin'),
          color: AppColors.award,
        ),
      ],
    );
  }

  Widget _buildReadOnlyBanner(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: AppColors.info),
          const SizedBox(width: 10),
          Text(
            'View only — role changes require Super Admin privileges.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.info,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(
    BuildContext context,
    ThemeData theme,
    List<UserDirectoryEntry> users,
    bool isSuperAdmin,
    bool isAdmin,
    String? currentUserId,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            // ── Sticky header ─────────────────────────────
            _buildTableHeader(theme),
            Divider(
              height: 1,
              thickness: 1,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),

            // ── Virtualized rows ──────���───────────────────
            Expanded(
              child: ListView.builder(
                controller: _tableScrollController,
                itemExtent: 65.0, // 64px row + 1px border
                itemCount: users.length,
                itemBuilder: (_, i) => UserDirectoryRow(
                  entry: users[i],
                  isSuperAdmin: isSuperAdmin,
                  isAdmin: isAdmin,
                  isSelf: users[i].userId == currentUserId,
                  onRoleSelected: (newRole) =>
                      _confirmAndChangeRole(users[i], newRole),
                  onAssignClubRole: () =>
                      _showAssignClubRoleDialog(users[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeader(ThemeData theme) {
    final sortState = ref.watch(userSortProvider);

    return Container(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          // Avatar column spacer — aligns with the 44px avatar in each row
          const SizedBox(width: 44 + 12),
          Expanded(
            flex: 4,
            child: _sortableHeader(
              'User', SortColumn.name, sortState, theme,
            ),
          ),
          Expanded(
            flex: 3,
            child: _sortableHeader(
              'Current Role', SortColumn.role, sortState, theme,
            ),
          ),
          SizedBox(
            width: 120,
            child: _sortableHeader(
              'Joined', SortColumn.joinedAt, sortState, theme,
            ),
          ),
          // Actions header — hidden at rest, matches hover-reveal column width
          const SizedBox(
            width: 192,
            child: Text(
              'Actions',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  /// Tappable column label with a sort-direction indicator.
  Widget _sortableHeader(
    String label,
    SortColumn column,
    UserSortState sortState,
    ThemeData theme,
  ) {
    final isActive = sortState.column == column;
    final activeColor = theme.colorScheme.primary;
    final inactiveColor = theme.colorScheme.onSurface.withValues(alpha: 0.35);

    return GestureDetector(
      onTap: () => ref.read(userSortProvider.notifier).sortBy(column),
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: isActive ? activeColor : null,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            isActive
                ? (sortState.ascending
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded)
                : Icons.unfold_more_rounded,
            size: 14,
            color: isActive ? activeColor : inactiveColor,
          ),
        ],
      ),
    );
  }

  // ── Empty/Error States ───────────────────────────────────────

  Widget _buildEmpty(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 64,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text('No users registered yet', style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }

  Widget _buildNoResults(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 56,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 12),
          Text(
            'No users match your search',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              _searchController.clear();
              setState(() => _roleFilter = null);
            },
            child: const Text('Clear filters'),
          ),
        ],
      ),
    );
  }

  Widget _buildError(ThemeData theme, Object err) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            'Failed to load users',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            err.toString(),
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => ref.invalidate(userDirectoryProvider),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
