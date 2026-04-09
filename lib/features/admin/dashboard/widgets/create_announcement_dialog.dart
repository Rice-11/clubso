/// Create Official Announcement Dialog — FR 3.5.
///
/// Vercel-style dialog: minimal chrome, theme-adaptive surface colors,
/// brand color used sparingly (focus borders + primary CTA only).
/// Published posts bypass the approval queue (status = 'approved').
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/admin_session_provider.dart';
import '../services/admin_content_service.dart';

/// Dialog for composing and publishing an official university announcement.
///
/// Returns `true` via `Navigator.pop` on successful publish so the caller
/// can refresh its state.
class CreateAnnouncementDialog extends ConsumerStatefulWidget {
  const CreateAnnouncementDialog({super.key});

  @override
  ConsumerState<CreateAnnouncementDialog> createState() =>
      _CreateAnnouncementDialogState();
}

class _CreateAnnouncementDialogState
    extends ConsumerState<CreateAnnouncementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSticky = true;
  bool _isPublishing = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isPublishing = true);

    try {
      final universityId = await ref.read(adminUniversityIdProvider.future);

      await AdminContentService.instance.createOfficialAnnouncement(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        universityId: universityId,
        isSticky: _isSticky,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      AppToast.showError(context, 'Failed to publish: $e');
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Dialog(
      backgroundColor: cs.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Brand-tinted icon
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.brand.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: AppColors.brand,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'New Announcement',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 13,
                              color: AppColors.brand,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Official · bypasses approval queue',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: cs.onSurfaceVariant,
                    ),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(32, 32),
                      padding: EdgeInsets.zero,
                    ),
                    tooltip: 'Cancel',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            Divider(height: 1, color: cs.outlineVariant),
            const SizedBox(height: 20),

            // ── Form ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title field
                    _FieldLabel(label: 'Title', cs: cs),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _titleController,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                        fontSize: 14,
                      ),
                      decoration: _inputDecoration(
                        cs: cs,
                        hint: 'e.g. Campus Facilities Update — April 2026',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'A title is required.';
                        }
                        if (v.trim().length < 5) {
                          return 'Title must be at least 5 characters.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Content textarea
                    _FieldLabel(label: 'Body', cs: cs),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _contentController,
                      maxLines: 5,
                      textInputAction: TextInputAction.newline,
                      style: TextStyle(
                        color: cs.onSurface,
                        fontSize: 14,
                      ),
                      decoration: _inputDecoration(
                        cs: cs,
                        hint:
                            'Write the full announcement text here. '
                            'Be clear and concise for students.',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Body is required.';
                        }
                        if (v.trim().length < 10) {
                          return 'Body must be at least 10 characters.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Sticky toggle row
                    _StickyToggleTile(
                      value: _isSticky,
                      onChanged: (v) => setState(() => _isSticky = v),
                      cs: cs,
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // ── Footer ────────────────────────────────────────────────────
            Divider(height: 1, color: cs.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              child: Row(
                children: [
                  Text(
                    'Visible to all students immediately.',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed:
                        _isPublishing ? null : () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: cs.onSurfaceVariant,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _isPublishing ? null : _publish,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                      disabledBackgroundColor:
                          AppColors.brand.withValues(alpha: 0.35),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    icon: _isPublishing
                        ? SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.black.withValues(alpha: 0.6),
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 15),
                    label: Text(_isPublishing ? 'Publishing…' : 'Publish'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required ColorScheme cs,
    required String hint,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: cs.onSurfaceVariant, fontSize: 14),
      filled: true,
      fillColor: cs.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: cs.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: cs.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: cs.error, width: 1.5),
      ),
    );
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.cs});

  final String label;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    );
  }
}

class _StickyToggleTile extends StatelessWidget {
  const _StickyToggleTile({
    required this.value,
    required this.onChanged,
    required this.cs,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: value
            ? AppColors.brand.withValues(alpha: 0.08)
            : cs.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: value ? AppColors.brand.withValues(alpha: 0.3) : cs.outline,
        ),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        title: Text(
          'Pin to top of student feed',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
        ),
        subtitle: Text(
          value
              ? 'Appears first for all students until unpinned.'
              : 'Appears in chronological order.',
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
        secondary: Icon(
          value ? Icons.push_pin_rounded : Icons.push_pin_outlined,
          color: value ? AppColors.brand : cs.onSurfaceVariant,
          size: 20,
        ),
        activeThumbColor: AppColors.brand,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      ),
    );
  }
}
