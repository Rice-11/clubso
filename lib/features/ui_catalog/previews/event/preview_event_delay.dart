/// Preview: Event Delay — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewEventDelay extends StatefulWidget {
  const PreviewEventDelay({super.key});

  @override
  State<PreviewEventDelay> createState() => _PreviewEventDelayState();
}

class _PreviewEventDelayState extends State<PreviewEventDelay> {
  int _delayMinutes = 15;
  final _reasonController = TextEditingController();
  bool _isLoading = false;

  static const _presets = [15, 30, 45, 60];

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _isLoading = true);
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Delay Event'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Delay duration ────────────────────────────────────
            Text(
              'Delay Duration',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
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

            // ── Slider ────────────────────────────────────────────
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

            // ── Reason ────────────────────────────────────────────
            Text(
              'Reason (optional)',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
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

            // ── Info banner ────────────────────────────────────────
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

            // ── Submit button ─────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.warning,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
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
