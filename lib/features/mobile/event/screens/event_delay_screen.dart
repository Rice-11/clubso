library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/providers.dart';

class EventDelayScreen extends ConsumerStatefulWidget {
  const EventDelayScreen({super.key, required this.eventId, this.clubId = ''});

  final String eventId;
  final String clubId;

  @override
  ConsumerState<EventDelayScreen> createState() => _EventDelayScreenState();
}

class _EventDelayScreenState extends ConsumerState<EventDelayScreen> {
  int _delayMinutes = 15;
  final _reasonController = TextEditingController();

  static const _presets = [15, 30, 45, 60];

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await ref
        .read(eventActionProvider.notifier)
        .delay(
          eventId: widget.eventId,
          clubId: widget.clubId,
          delayMinutes: _delayMinutes,
          reason: _reasonController.text.trim().isEmpty
              ? null
              : _reasonController.text.trim(),
        );

    if (ok && mounted) {
      AppToast.showSuccess(
        context,
        'Event delayed by $_delayMinutes minutes. Registrants notified.',
      );
      context.pop();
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

    return Scaffold(
      appBar: AppBar(title: const Text('Delay Event')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delay Duration',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: _presets.map((mins) {
                final selected = _delayMinutes == mins;
                return FilterChip(
                  label: Text('$mins min'),
                  selected: selected,
                  onSelected: (_) => setState(() => _delayMinutes = mins),
                  selectedColor: AppColors.brandLight,
                  checkmarkColor: AppColors.brandDark,
                  side: BorderSide(
                    color: selected ? AppColors.brand : AppColors.grey,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Custom: '),
                Expanded(
                  child: Slider(
                    value: _delayMinutes.toDouble(),
                    min: 5,
                    max: 120,
                    divisions: 23,
                    label: '$_delayMinutes min',
                    activeColor: AppColors.brand,
                    onChanged: (v) => setState(() => _delayMinutes = v.round()),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: Text(
                    '$_delayMinutes min',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Reason (optional)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g. Speaker running late',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.notifications_outlined,
                    color: AppColors.info,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All registered attendees will be notified of the delay.',
                      style: TextStyle(fontSize: 12, color: AppColors.info),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: state.isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.warning,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: state.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Delay Event & Notify',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
