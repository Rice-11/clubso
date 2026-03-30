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
import 'package:clubso/core/services/audit_service.dart';
import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/features/admin/club_registry/services/club_management_service.dart';
import 'package:clubso/features/mobile/club/providers/club_registry_providers.dart';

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
                    fillColor: const Color(0xFFF2F3F5),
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
        DataCell(_CategoryChip(category: club.category)),
        DataCell(Text(club.facultyId ?? '—')),
        DataCell(_StatusChip(status: club.status)),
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
          isSuperAdmin
              ? OutlinedButton.icon(
                  onPressed: () => _showEditDialog(context, club),
                  icon: const Icon(Icons.edit_rounded, size: 15),
                  label: const Text('Edit', style: TextStyle(fontSize: 12)),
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
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  /// Show the Register Club modal dialog.
  void _showRegisterDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => _RegisterClubDialog(parentRef: ref),
    );
  }

  /// Show the Edit Club modal dialog for an existing club.
  void _showEditDialog(BuildContext context, ClubModel club) {
    showDialog(
      context: context,
      builder: (ctx) => _EditClubDialog(club: club, parentRef: ref),
    );
  }
}

// ============================================================
// Register Club Dialog (FR 2.1)
// ============================================================

/// Modal form for registering a new club.
///
/// Only accessible by Super Admins. Validates for duplicate names,
/// enforces Academic → Faculty ID pairing, and fires an audit log.
class _RegisterClubDialog extends StatefulWidget {
  const _RegisterClubDialog({required this.parentRef});

  final WidgetRef parentRef;

  @override
  State<_RegisterClubDialog> createState() => _RegisterClubDialogState();
}

class _RegisterClubDialogState extends State<_RegisterClubDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _facultyController = TextEditingController();

  String _category = ClubCategory.academic.label;
  String _status = ClubStatus.active.value;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _facultyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            Icons.add_circle_rounded,
            color: theme.colorScheme.primary,
            size: 28,
          ),
          const SizedBox(width: 10),
          const Text('Register New Club'),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Error Banner ──────────────────────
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

                // ── Club Name ─────────────────────────
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Club Name *',
                    hintText: 'e.g. FOCS Computing Society',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.badge_rounded),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Club name is required';
                    }
                    if (v.trim().length < 3) {
                      return 'Name must be at least 3 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // ── Category Dropdown ──────────────────
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: 'Category *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.category_rounded),
                  ),
                  items: ClubCategory.values
                      .map((c) => DropdownMenuItem(value: c.label, child: Text(c.label)))
                      .toList(),
                  onChanged: (v) => setState(() {
                    _category = v ?? ClubCategory.academic.label;
                    // Clear faculty if switching away from Academic
                    if (_category != ClubCategory.academic.label) {
                      _facultyController.clear();
                    }
                  }),
                ),

                const SizedBox(height: 16),

                // ── Faculty ID (Academic only) ─────────
                if (_category == 'Academic') ...[
                  TextFormField(
                    controller: _facultyController,
                    decoration: InputDecoration(
                      labelText: 'Faculty ID *',
                      hintText: 'e.g. FOCS, FOBE, FOSH',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      prefixIcon: const Icon(Icons.school_rounded),
                    ),
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) {
                      if (_category == 'Academic' &&
                          (v == null || v.trim().isEmpty)) {
                        return 'Faculty ID is required for Academic clubs';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Description ────────────────────────
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    hintText: 'Brief description of the club...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.description_rounded),
                  ),
                  maxLines: 3,
                ),

                const SizedBox(height: 16),

                // ── Status Dropdown ────────────────────
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: InputDecoration(
                    labelText: 'Initial Status *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.toggle_on_rounded),
                  ),
                  items: ClubStatus.values.map((s) {
                    return DropdownMenuItem(value: s.value, child: Text(s.label));
                  }).toList(),
                  onChanged: (v) => setState(() {
                    _status = v ?? ClubStatus.active.value;
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _isSubmitting ? null : _handleSubmit,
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
          label: Text(_isSubmitting ? 'Registering...' : 'Register Club'),
        ),
      ],
    );
  }

  Future<void> _handleSubmit() async {
    // Clear previous error
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final service = widget.parentRef.read(clubRegistryServiceProvider);
      final name = _nameController.text.trim();

      // Register the club (includes duplicate check)
      final newClub = await service.registerNewClub(
        name: name,
        category: _category,
        description: _descriptionController.text.trim(),
        facultyId: _category == 'Academic'
            ? _facultyController.text.trim().toUpperCase()
            : null,
        status: _status,
      );

      // ── Audit Trail ──────────────────────────
      final adminProfile = widget.parentRef.read(adminProfileProvider).value;

      AuditService.instance.logAction(
        action: 'CLUB_REGISTRATION',
        entity: 'club',
        description:
            '[CLUB_REGISTRATION] Admin ${adminProfile?.id ?? 'unknown'} '
            'registered new society: ${newClub.name}',
        metadata: {
          'club_id': newClub.id,
          'club_name': newClub.name,
          'category': newClub.category,
          'faculty_id': newClub.facultyId,
          'status': newClub.status,
        },
      );

      // Refresh the club list
      widget.parentRef.invalidate(adminClubListProvider);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${newClub.name}" registered successfully!'),
            backgroundColor: AppColors.success,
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

// ============================================================
// Edit Club Dialog (FR 2.1)
// ============================================================

/// Modal form for editing an existing club's details.
///
/// Only accessible by Super Admins. Allows updating Name, Category, and
/// Status. Validates against duplicate names (excluding the current club).
class _EditClubDialog extends StatefulWidget {
  const _EditClubDialog({required this.club, required this.parentRef});

  final ClubModel club;
  final WidgetRef parentRef;

  @override
  State<_EditClubDialog> createState() => _EditClubDialogState();
}

class _EditClubDialogState extends State<_EditClubDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  late String _category;
  late String _status;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.club.name);
    _category = widget.club.category;
    _status = widget.club.status;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            Icons.edit_rounded,
            color: theme.colorScheme.primary,
            size: 26,
          ),
          const SizedBox(width: 10),
          const Text('Edit Club'),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Error Banner ──────────────────────────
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

                // ── Club Name ─────────────────────────────
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Club Name *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.badge_rounded),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Club name is required';
                    }
                    if (v.trim().length < 3) {
                      return 'Name must be at least 3 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // ── Category Dropdown ─────────────────────
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: 'Category *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.category_rounded),
                  ),
                  items: ClubCategory.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.label,
                          child: Text(c.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _category = v ?? _category),
                ),

                const SizedBox(height: 16),

                // ── Status Dropdown ───────────────────────
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: InputDecoration(
                    labelText: 'Status *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.toggle_on_rounded),
                  ),
                  items: ClubStatus.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.value,
                          child: Text(s.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _status = v ?? _status),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _isSubmitting ? null : _handleSubmit,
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
          label: Text(_isSubmitting ? 'Saving...' : 'Save Changes'),
        ),
      ],
    );
  }

  Future<void> _handleSubmit() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final service = widget.parentRef.read(clubManagementServiceProvider);
      await service.updateClubDetails(
        clubId: widget.club.id,
        oldName: widget.club.name,
        newName: _nameController.text.trim(),
        newCategory: _category,
        newStatus: _status,
      );

      widget.parentRef.invalidate(adminClubListProvider);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${_nameController.text.trim()}" updated successfully.'),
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

// ============================================================
// Badge Chips
// ============================================================

/// Category badge chip for the data table.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        category,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  static Color _categoryColor(String category) {
    if (category == ClubCategory.academic.label) return AppColors.info;
    if (category == ClubCategory.sports.label) return AppColors.success;
    if (category == ClubCategory.arts.label) return AppColors.warning;
    if (category == ClubCategory.cultural.label) return AppColors.danger;
    return AppColors.brand;
  }
}

/// Status badge chip for the data table.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final statusEnum = ClubStatus.fromValue(status);
    final (Color color, String label, IconData? icon) = switch (statusEnum) {
      ClubStatus.active => (AppColors.success, statusEnum.label, null),
      ClubStatus.ghost => (
        AppColors.warning,
        statusEnum.label,
        Icons.visibility_off_rounded,
      ),
      ClubStatus.inactive => (AppColors.greyDark, statusEnum.label, null),
      ClubStatus.pending => (AppColors.warning, statusEnum.label, null),
      ClubStatus.suspended => (AppColors.danger, statusEnum.label, null),
      ClubStatus.dissolved => (AppColors.danger, statusEnum.label, null),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
