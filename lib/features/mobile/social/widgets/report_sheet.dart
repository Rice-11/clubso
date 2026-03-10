library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/report_model.dart';
import '../repositories/social_repository.dart';

/// Bottom sheet for reporting a post or comment.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({
    required this.reporterId,
    required this.contentType,
    required this.targetId,
    super.key,
  });

  final String reporterId;
  final ContentType contentType;
  final String targetId;

  static Future<void> show(
    BuildContext context, {
    required String reporterId,
    required ContentType contentType,
    required String targetId,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ReportSheet(
        reporterId: reporterId,
        contentType: contentType,
        targetId: targetId,
      ),
    );
  }

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  String? _selectedReason;
  final _detailsController = TextEditingController();
  bool _isLoading = false;

  static const _reasons = [
    'Spam or misleading',
    'Harassment or bullying',
    'Inappropriate content',
    'Hate speech',
    'Misinformation',
    'Other',
  ];

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedReason == null) return;
    setState(() => _isLoading = true);
    try {
      await SocialRepository.instance.reportContent(
        reporterId: widget.reporterId,
        contentType: widget.contentType,
        targetId: widget.targetId,
        reason: _selectedReason!,
        details: _detailsController.text.trim().isEmpty
            ? null
            : _detailsController.text.trim(),
      );
      if (mounted) {
        Navigator.pop(context);
        AppToast.showSuccess(context, 'Report submitted. Thank you.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppToast.showError(context, 'Failed to submit report.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Report Content', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Why are you reporting this?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 16),
            RadioGroup<String>(
              groupValue: _selectedReason,
              onChanged: (v) => setState(() => _selectedReason = v),
              child: Column(
                children: _reasons
                    .map(
                      (reason) => RadioListTile<String>(
                        title: Text(reason),
                        value: reason,
                        contentPadding: EdgeInsets.zero,
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Additional details (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _selectedReason != null && !_isLoading
                  ? _submit
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.white,
                        ),
                      ),
                    )
                  : const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }
}
