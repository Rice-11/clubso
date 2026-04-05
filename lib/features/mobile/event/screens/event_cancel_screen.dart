library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/providers.dart';

class EventCancelSheet extends ConsumerStatefulWidget {
  const EventCancelSheet({
    super.key,
    required this.eventId,
    this.clubId = '',
  });

  final String eventId;
  final String clubId;

  static void show(
    BuildContext context, {
    required String eventId,
    required String clubId,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EventCancelSheet(eventId: eventId, clubId: clubId),
    );
  }

  @override
  ConsumerState<EventCancelSheet> createState() => _EventCancelSheetState();
}

class _EventCancelSheetState extends ConsumerState<EventCancelSheet> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      AppToast.showError(context, 'Please provide a cancellation reason');
      return;
    }

    final ok = await ref
        .read(eventActionProvider.notifier)
        .cancel(
          widget.eventId,
          clubId: widget.clubId,
          reason: reason,
        );

    if (ok && mounted) {
      AppToast.showSuccess(
        context,
        'Event cancelled. All registrants have been notified.',
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(eventActionProvider);
    final theme = Theme.of(context);

    ref.listen(eventActionProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Drag handle ───────────────────────────────────────────────
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Title ─────────────────────────────────────────────────────
            Text(
              'Cancel Event',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),

            // ── Reason field ──────────────────────────────────────────────
            Text(
              'Cancellation Reason',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonController,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                hintText:
                    'e.g. Venue unavailable, insufficient registrations...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Warning banner ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.notifications_outlined,
                    color: AppColors.danger,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All registered and waitlisted attendees will be notified '
                      'of the cancellation and reason.',
                      style: TextStyle(fontSize: 12, color: AppColors.danger),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Submit ────────────────────────────────────────────────────
            AppFilledButton(
              onPressed: state.isLoading ? null : _submit,
              backgroundColor: AppColors.danger,
              child: const Text('Cancel Event & Notify'),
            ),
          ],
        ),
      ),
    );
  }
}
