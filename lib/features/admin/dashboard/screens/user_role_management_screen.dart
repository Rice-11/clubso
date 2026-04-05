/// User Role Management Screen — FR 3.1.
///
/// Admin-only screen for viewing the full user directory and promoting
/// or revoking system-level roles (student / club_admin / super_admin).
///
/// Access restriction:
///   • All admins can VIEW the table.
///   • Only Super Admins can CHANGE roles.
///   • Admins cannot change their own role (self-demotion guard).
library;

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/club_model.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../mobile/club/providers/club_registry_providers.dart';
import '../providers/user_directory_provider.dart';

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
      builder: (ctx) => _RoleChangeDialog(entry: entry, newRole: newRole),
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
      builder: (ctx) => _AssignClubRoleDialog(entry: entry),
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
          const _SuperAdminBadge(),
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
        _RoleFilterChip(
          label: 'All',
          selected: _roleFilter == null,
          onSelected: () => setState(() => _roleFilter = null),
        ),
        const SizedBox(width: 6),
        _RoleFilterChip(
          label: 'Student',
          selected: _roleFilter == 'student',
          onSelected: () => setState(() => _roleFilter = 'student'),
          color: AppColors.brand,
        ),
        const SizedBox(width: 6),
        _RoleFilterChip(
          label: 'Uni Admin',
          selected: _roleFilter == 'club_admin',
          onSelected: () => setState(() => _roleFilter = 'club_admin'),
          color: AppColors.info,
        ),
        const SizedBox(width: 6),
        _RoleFilterChip(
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

            // ── Virtualized rows ──────────────────────────
            // itemExtent tells Flutter the exact pixel height of every item
            // upfront, so it can skip the layout phase entirely during scroll
            // and jump straight to paint — the single highest FPS gain
            // available on Flutter Web for fixed-height lists.
            Expanded(
              child: ListView.builder(
                controller: _tableScrollController,
                itemExtent: 65.0, // 64px row + 1px border
                itemCount: users.length,
                itemBuilder: (_, i) => _UserDirectoryRow(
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
  ///
  /// Active column: label + arrow (up = ascending, down = descending).
  /// Inactive column: label + faint double-arrow hinting it is sortable.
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

// ════════════════════════════════════════════════════════════════
// User Directory Row (virtualized, hover-aware)
// ════════════════════════════════════════════════════════════════

/// Single row in the user directory list.
///
/// Uses [MouseRegion] to reveal action buttons on hover — a web-native
/// affordance that reduces visual clutter in the resting state.
/// [_dateFormat] is [static final] — allocated once, not per-row.
class _UserDirectoryRow extends StatefulWidget {
  const _UserDirectoryRow({
    required this.entry,
    required this.isSuperAdmin,
    required this.isAdmin,
    required this.isSelf,
    required this.onRoleSelected,
    required this.onAssignClubRole,
  });

  final UserDirectoryEntry entry;
  final bool isSuperAdmin;
  final bool isAdmin;
  final bool isSelf;
  final ValueChanged<String> onRoleSelected;
  final VoidCallback onAssignClubRole;

  static final _dateFormat = DateFormat('dd MMM yyyy');

  @override
  State<_UserDirectoryRow> createState() => _UserDirectoryRowState();
}

class _UserDirectoryRowState extends State<_UserDirectoryRow> {
  bool _hovered = false;

  /// Deterministic background colour for the initials avatar derived from
  /// the user's name hash — consistent across sessions.
  Color _avatarColor(ThemeData theme) {
    final palette = [
      AppColors.brand,
      AppColors.info,
      AppColors.warning,
      AppColors.success,
      AppColors.danger,
      AppColors.award,
    ];
    final hash = widget.entry.displayName.codeUnits.fold(0, (a, b) => a + b);
    return palette[hash % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canChangeRole = widget.isSuperAdmin && !widget.isSelf;
    final canAssignClubRole = widget.isAdmin && !widget.isSelf;

    final initials = widget.entry.displayName.isNotEmpty
        ? widget.entry.displayName
            .trim()
            .split(' ')
            .take(2)
            .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
            .join()
        : '?';

    final avatarBg = _avatarColor(theme);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        color: _hovered
            ? theme.colorScheme.onSurface.withValues(alpha: 0.04)
            : Colors.transparent,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outlineVariant
                    .withValues(alpha: 0.25),
              ),
            ),
          ),
          child: SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  // ── Initials avatar ─────────────────────────
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: avatarBg.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: avatarBg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // ── User name + email ──────────────────────
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.entry.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.entry.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // ── Current Role ───────────────────────────
                  Expanded(
                    flex: 3,
                    child: _RoleBadge(role: widget.entry.role),
                  ),

                  // ── Joined ─────────────────────────────────
                  SizedBox(
                    width: 120,
                    child: Text(
                      widget.entry.createdAt != null
                          ? _UserDirectoryRow._dateFormat
                              .format(widget.entry.createdAt!.toLocal())
                          : '—',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6),
                      ),
                    ),
                  ),

                  // ── Actions (revealed on hover) ────────────
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: _hovered ? 1.0 : 0.0,
                    child: SizedBox(
                      width: 192,
                      child: widget.isSelf
                          ? Tooltip(
                              message: 'You cannot change your own role',
                              child: Chip(
                                label: const Text(
                                  'You',
                                  style: TextStyle(fontSize: 11),
                                ),
                                backgroundColor: theme
                                    .colorScheme.surfaceContainerHighest,
                                side: BorderSide.none,
                                padding: EdgeInsets.zero,
                              ),
                            )
                          : (canChangeRole || canAssignClubRole)
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (canChangeRole) ...[
                                      _ChangeRoleButton(
                                        entry: widget.entry,
                                        onRoleSelected:
                                            widget.onRoleSelected,
                                      ),
                                      if (canAssignClubRole)
                                        const SizedBox(width: 6),
                                    ],
                                    if (canAssignClubRole)
                                      Tooltip(
                                        message: 'Assign club role',
                                        child: OutlinedButton(
                                          onPressed: widget.onAssignClubRole,
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.all(7),
                                            minimumSize:
                                                const Size(34, 34),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            side: BorderSide(
                                              color: theme
                                                  .colorScheme.outlineVariant,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.group_add_rounded,
                                            size: 15,
                                          ),
                                        ),
                                      ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Change Role Button
// ════════════════════════════════════════════════════════════════

/// Compact outlined button showing all role options in a dropdown menu.
class _ChangeRoleButton extends StatelessWidget {
  const _ChangeRoleButton({
    required this.entry,
    required this.onRoleSelected,
  });

  final UserDirectoryEntry entry;
  final ValueChanged<String> onRoleSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Change role',
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: onRoleSelected,
      itemBuilder: (_) => kAssignableRoles
          .where((r) => r != entry.role)
          .map(
            (r) => PopupMenuItem<String>(
              value: r,
              child: Row(
                children: [
                  _RoleDot(role: r),
                  const SizedBox(width: 10),
                  Text(roleLabel(r), style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          )
          .toList(),
      child: OutlinedButton.icon(
        onPressed: null, // tap handled by PopupMenuButton
        icon: const Icon(Icons.swap_horiz_rounded, size: 16),
        label: const Text('Change Role', style: TextStyle(fontSize: 13)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          side: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Role Change Confirmation Dialog
// ════════════════════════════════════════════════════════════════

class _RoleChangeDialog extends StatelessWidget {
  const _RoleChangeDialog({required this.entry, required this.newRole});

  final UserDirectoryEntry entry;
  final String newRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            Icons.manage_accounts_rounded,
            color: AppColors.warning,
            size: 26,
          ),
          const SizedBox(width: 10),
          const Text('Confirm Role Change'),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User summary
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppColors.brand.withValues(alpha: 0.15),
                    child: Text(
                      entry.displayName.isNotEmpty
                          ? entry.displayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          entry.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Role change arrow
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoleBadge(role: entry.role),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    size: 20,
                  ),
                ),
                _RoleBadge(role: newRole),
              ],
            ),

            const SizedBox(height: 16),

            // Warning note
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'This action is logged in the system audit trail and '
                    'takes effect immediately.',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.warning,
            foregroundColor: AppColors.white,
          ),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Confirm Change'),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Reusable small widgets
// ════════════════════════════════════════════════════════════════

/// Colored pill badge for a role string.
class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    final color = _colorForRole(role);
    final icon = _iconForRole(role);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            roleLabel(role),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  static Color _colorForRole(String role) => switch (role) {
        'super_admin' => AppColors.award,
        'club_admin'  => AppColors.info,
        _             => AppColors.brand,
      };

  static IconData _iconForRole(String role) => switch (role) {
        'super_admin' => Icons.star_rounded,
        'club_admin'  => Icons.admin_panel_settings_rounded,
        _             => Icons.school_rounded,
      };
}

/// Small colored dot used in the popup menu.
class _RoleDot extends StatelessWidget {
  const _RoleDot({required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    final color = switch (role) {
      'super_admin' => AppColors.award,
      'club_admin'  => AppColors.info,
      _             => AppColors.brand,
    };
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Filter chip for the role filter row.
class _RoleFilterChip extends StatelessWidget {
  const _RoleFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.primary;

    return GestureDetector(
      onTap: onSelected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? effectiveColor.withValues(alpha: 0.12)
              : theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? effectiveColor.withValues(alpha: 0.5)
                : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? effectiveColor
                : theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// Assign Club Role Dialog
// ════════════════════════════════════════════════════════════════

/// Dialog for assigning a user a role within a specific club.
///
/// Loads the active club list via [adminClubListProvider] and lets the
/// admin pick a club + role. Upserts a [club_memberships] row, so
/// existing members get their role updated rather than duplicated.
class _AssignClubRoleDialog extends ConsumerStatefulWidget {
  const _AssignClubRoleDialog({required this.entry});

  final UserDirectoryEntry entry;

  @override
  ConsumerState<_AssignClubRoleDialog> createState() =>
      _AssignClubRoleDialogState();
}

class _AssignClubRoleDialogState
    extends ConsumerState<_AssignClubRoleDialog> {
  ClubModel? _selectedClub;
  String _selectedRole = 'member';
  bool _isSubmitting = false;
  String? _errorMessage;

  static const _clubRoles = [
    ('member', 'Member'),
    ('committee', 'Committee'),
    ('treasurer', 'Treasurer'),
    ('secretary', 'Secretary'),
    ('vice_president', 'Vice President'),
    ('president', 'President'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubsAsync = ref.watch(adminClubListProvider);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.group_add_rounded, color: AppColors.brand, size: 26),
          const SizedBox(width: 10),
          const Text('Assign Club Role'),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Error Banner ──────────────────────────────
            if (_errorMessage != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_rounded,
                      color: theme.colorScheme.error,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── User Summary ──────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.brand.withValues(alpha: 0.15),
                    child: Text(
                      widget.entry.displayName.isNotEmpty
                          ? widget.entry.displayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.entry.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          widget.entry.email,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Club Dropdown ─────────────────────────────
            clubsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (e, _) => Text(
                'Failed to load clubs: $e',
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 13,
                ),
              ),
              data: (clubs) {
                final active = clubs
                    .where((c) => c.status == 'active')
                    .toList();
                return DropdownButtonFormField<ClubModel>(
                  initialValue: _selectedClub,
                  decoration: InputDecoration(
                    labelText: 'Select Club *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.groups_rounded),
                    isDense: true,
                  ),
                  hint: const Text('Choose a club...'),
                  items: active
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            c.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedClub = v),
                );
              },
            ),

            const SizedBox(height: 16),

            // ── Role Dropdown ─────────────────────────────
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: InputDecoration(
                labelText: 'Club Role *',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                prefixIcon: const Icon(Icons.badge_rounded),
                isDense: true,
              ),
              items: _clubRoles
                  .map(
                    (r) => DropdownMenuItem(
                      value: r.$1,
                      child: Text(r.$2),
                    ),
                  )
                  .toList(),
              onChanged: (v) =>
                  setState(() => _selectedRole = v ?? 'committee'),
            ),

            const SizedBox(height: 8),

            // ── Info Note ─────────────────────────────────
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'If this user is already a member of the selected club, '
                    'their role will be updated.',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _isSubmitting ? null : _handleSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brand,
            foregroundColor: AppColors.white,
          ),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(_isSubmitting ? 'Assigning...' : 'Assign Role'),
        ),
      ],
    );
  }

  Future<void> _handleSubmit() async {
    if (_selectedClub == null) {
      setState(() => _errorMessage = 'Please select a club.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await UserDirectoryService.instance.assignClubRole(
        profileId: widget.entry.id,
        clubId: _selectedClub!.id,
        clubName: _selectedClub!.name,
        role: _selectedRole,
      );

      if (mounted) {
        final roleMatch =
            _clubRoles.firstWhereOrNull((r) => r.$1 == _selectedRole);
        final roleLabel = roleMatch?.$2 ?? _selectedRole;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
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
                    '${widget.entry.displayName} assigned as $roleLabel '
                    'in ${_selectedClub!.name}.',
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
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }
}

/// Super Admin badge shown in the header when the viewer has full privileges.
class _SuperAdminBadge extends StatelessWidget {
  const _SuperAdminBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.award.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.award.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.star_rounded, size: 14, color: AppColors.award),
          SizedBox(width: 5),
          Text(
            'Super Admin',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.award,
            ),
          ),
        ],
      ),
    );
  }
}
