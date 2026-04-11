/// Register Club Dialog — FR 2.1.
///
/// Extracted from `club_registry_screen.dart` to reduce file size.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/services/audit_service.dart';
import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/features/admin/club_registry/providers/providers.dart';
import 'package:clubso/features/admin/dashboard/providers/admin_session_provider.dart';

/// Modal form for registering a new club.
///
/// Only accessible by Super Admins. Validates for duplicate names,
/// enforces Academic -> Faculty ID pairing, and fires an audit log.
class RegisterClubDialog extends StatefulWidget {
  const RegisterClubDialog({super.key, required this.parentRef});

  final WidgetRef parentRef;

  @override
  State<RegisterClubDialog> createState() => _RegisterClubDialogState();
}

class _RegisterClubDialogState extends State<RegisterClubDialog> {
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
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.label,
                          child: Text(c.label),
                        ),
                      )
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
                    return DropdownMenuItem(
                      value: s.value,
                      child: Text(s.label),
                    );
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

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);

    try {
      // Resolve the admin's university and profile IDs before calling the
      // service — ensures the club is scoped to the correct university.
      final session = await widget.parentRef.read(adminSessionProvider.future);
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
        universityId: session.universityId,
        adminProfileId: session.profileId,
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
      widget.parentRef.invalidate(adminClubRegistryPageProvider);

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
