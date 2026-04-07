/// Create Official Announcement Dialog — FR 3.5.
///
/// Premium enterprise communication aesthetic.
/// Published posts bypass the approval queue (status = 'approved').
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/admin_session_provider.dart';
import '../services/admin_content_service.dart';

// ── Design tokens (dark sage theme) ───────────────────────────────────────────
const _kAccent = Color(0xFF3C7853);       // brand sage green
const _kAccentBg = Color(0xFF1B2B29);    // dark sage background
const _kOfficialFg = Color(0xFFF8F9FA);  // white text
const _kDivider = Color(0xFF2D3F3C);     // dark sage border
const _kSubtext = Color(0xFFC8CCCE);     // light grey
// ─────────────────────────────────────────────────────────────────────────────

/// Dialog for composing and publishing an official university announcement.
///
/// Returns `true` via `Navigator.pop` on successful publish so the caller
/// can display a confirmation snackbar.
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
      // Resolve the admin's university_id before publishing.
      // adminUniversityIdProvider throws a StateError if not configured.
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to publish: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header bar ─────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 12, 20),
              color: _kAccent,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: AppColors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'New Official Announcement',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Published immediately — bypasses approval queue',
                          style: TextStyle(fontSize: 12, color: AppColors.white.withValues(alpha: 0.7)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppColors.white.withValues(alpha: 0.7),
                    ),
                    tooltip: 'Cancel',
                  ),
                ],
              ),
            ),

            // ── Official badge strip ────────────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              color: _kAccentBg,
              child: Row(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 16,
                    color: AppColors.brand,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'OFFICIAL — University Administration',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _kOfficialFg,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),

            // ── Form ────────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title field
                    TextFormField(
                      controller: _titleController,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: 'Announcement Title',
                        hintText:
                            'e.g. Campus Facilities Update — March 2026',
                        prefixIcon: const Icon(
                          Icons.title_rounded,
                          size: 20,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.brand,
                            width: 1.5,
                          ),
                        ),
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
                    TextFormField(
                      controller: _contentController,
                      maxLines: 5,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        labelText: 'Announcement Body',
                        hintText:
                            'Write the full announcement text here. '
                            'Be clear and concise for students.',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.brand,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Announcement body is required.';
                        }
                        if (v.trim().length < 10) {
                          return 'Body must be at least 10 characters.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Sticky toggle
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: _isSticky
                            ? _kAccentBg
                            : AppColors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _isSticky
                              ? _kAccent.withValues(alpha: 0.35)
                              : _kDivider,
                        ),
                      ),
                      child: SwitchListTile(
                        value: _isSticky,
                        onChanged: (v) => setState(() => _isSticky = v),
                        title: const Text(
                          'Pin to top of student feed',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          _isSticky
                              ? 'Appears first for all students until unpinned.'
                              : 'Appears in chronological order.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _kSubtext,
                          ),
                        ),
                        secondary: Icon(
                          _isSticky
                              ? Icons.push_pin_rounded
                              : Icons.push_pin_outlined,
                          color: _isSticky ? _kAccent : _kSubtext,
                          size: 20,
                        ),
                        activeThumbColor: _kAccent,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // ── Divider ─────────────────────────────────────────────────────
            const Divider(height: 1, color: _kDivider),

            // ── Actions ─────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'This post is visible to all students immediately.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: _kSubtext,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed:
                        _isPublishing ? null : () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: _kSubtext,
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _isPublishing ? null : _publish,
                    style: FilledButton.styleFrom(
                      backgroundColor: _kAccent,
                      foregroundColor: AppColors.white,
                      disabledBackgroundColor: _kAccent.withValues(alpha: 0.4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    icon: _isPublishing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 16),
                    label: Text(
                      _isPublishing ? 'Publishing...' : 'Publish Now',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
