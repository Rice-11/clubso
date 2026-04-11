/// Shared governance input dialog for admin actions.
///
/// Captures a mandatory reason and a recovery deadline.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class GovernanceReasonDeadlineInput {
  const GovernanceReasonDeadlineInput({
    required this.reason,
    required this.recoveryDeadline,
  });

  final String reason;
  final DateTime recoveryDeadline;
}

Future<GovernanceReasonDeadlineInput?> showGovernanceReasonDeadlineDialog({
  required BuildContext context,
  required String clubName,
  required String title,
  required String subtitle,
  required String confirmLabel,
  required Color confirmColor,
  String reasonLabel = 'Reason',
  String deadlineLabel = 'Recovery deadline',
  String? initialReason,
}) {
  return showDialog<GovernanceReasonDeadlineInput>(
    context: context,
    builder: (dialogContext) => _GovernanceDialog(
      clubName: clubName,
      title: title,
      subtitle: subtitle,
      confirmLabel: confirmLabel,
      confirmColor: confirmColor,
      reasonLabel: reasonLabel,
      deadlineLabel: deadlineLabel,
      initialReason: initialReason ?? '',
    ),
  );
}

// ── Private StatefulWidget dialog ─────────────────────────────────────────────
//
// Using a StatefulWidget (instead of StatefulBuilder + external controller)
// ensures the TextEditingController is disposed in dispose(), which is called
// only after the widget is fully unmounted — not the moment Navigator.pop()
// is called. Disposing a controller while the TextFormField is still
// animating-out caused the _dependents.isEmpty InheritedElement assertion.

class _GovernanceDialog extends StatefulWidget {
  const _GovernanceDialog({
    required this.clubName,
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    required this.confirmColor,
    required this.reasonLabel,
    required this.deadlineLabel,
    required this.initialReason,
  });

  final String clubName;
  final String title;
  final String subtitle;
  final String confirmLabel;
  final Color confirmColor;
  final String reasonLabel;
  final String deadlineLabel;
  final String initialReason;

  @override
  State<_GovernanceDialog> createState() => _GovernanceDialogState();
}

class _GovernanceDialogState extends State<_GovernanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _reasonController;
  late DateTime _selectedDeadline;

  @override
  void initState() {
    super.initState();
    _reasonController = TextEditingController(text: widget.initialReason);
    _selectedDeadline = DateTime.now().add(const Duration(days: 30));
  }

  @override
  void dispose() {
    // Disposed here — AFTER the widget is fully unmounted, not when
    // Navigator.pop() is called (which starts the exit animation).
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    // Use the navigator overlay's context so InheritedTheme.capture() does
    // not register the ProviderScope's InheritedElement as a dependent of
    // the date-picker route.
    final overlayContext = Navigator.of(context).overlay!.context;
    final picked = await showDatePicker(
      context: overlayContext,
      initialDate: _selectedDeadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDeadline = DateTime(
          picked.year,
          picked.month,
          picked.day,
          23,
          59,
          59,
        );
      });
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      GovernanceReasonDeadlineInput(
        reason: _reasonController.text.trim(),
        recoveryDeadline: _selectedDeadline,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        '${widget.title}\n${widget.clubName}',
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.subtitle, style: theme.textTheme.bodySmall),
              const SizedBox(height: 14),
              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: widget.reasonLabel,
                  hintText: 'Provide clear governance justification.',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Reason is required.';
                  }
                  if (value.trim().length < 10) {
                    return 'Reason must be at least 10 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: widget.deadlineLabel,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_month_rounded),
                    onPressed: _pickDate,
                  ),
                ),
                child: Text(
                  _formatDate(_selectedDeadline),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'This decision is recorded in audit logs.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.55,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: widget.confirmColor,
            foregroundColor: AppColors.white,
          ),
          icon: const Icon(Icons.check_rounded, size: 16),
          label: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

String _formatDate(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  final year = value.year.toString();
  return '$day/$month/$year';
}
