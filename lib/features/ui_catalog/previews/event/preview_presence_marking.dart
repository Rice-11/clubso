/// Preview: Presence Marking — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

// ─────────────────────────────────────────
// Mock data
// ─────────────────────────────────────────

class _MockAttendee {
  _MockAttendee({
    required this.name,
    required this.studentId,
    this.marked = false,
  });

  final String name;
  final String studentId;
  bool marked;
}

final _kAttendees = [
  _MockAttendee(name: 'Ahmad Farhan', studentId: '22WMR12345'),
  _MockAttendee(name: 'Sarah Lee', studentId: '22WMR54321', marked: true),
  _MockAttendee(name: 'Muhammad Ali', studentId: '21WMR11111'),
  _MockAttendee(name: 'Priya Rajan', studentId: '21WMR22222', marked: true),
  _MockAttendee(name: 'Tan Wei Jie', studentId: '23WMR33333'),
  _MockAttendee(name: 'Nurul Ain', studentId: '23WMR44444'),
  _MockAttendee(name: 'Kevin Lim', studentId: '24WMR55555'),
  _MockAttendee(name: 'Siti Hajar', studentId: '24WMR66666', marked: true),
];

// ─────────────────────────────────────────
// Screen
// ─────────────────────────────────────────

class PreviewPresenceMarking extends StatefulWidget {
  const PreviewPresenceMarking({super.key});

  @override
  State<PreviewPresenceMarking> createState() => _PreviewPresenceMarkingState();
}

class _PreviewPresenceMarkingState extends State<PreviewPresenceMarking> {
  late final List<_MockAttendee> _attendees =
      _kAttendees.map((a) => _MockAttendee(name: a.name, studentId: a.studentId, marked: a.marked)).toList();

  bool _isSaving = false;

  void _mark(int idx) {
    setState(() {
      _attendees[idx].marked = true;
      _isSaving = true;
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _isSaving = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mark Attendance'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: AppColors.brand,
                  strokeWidth: 2,
                ),
              ),
            ),
        ],
      ),
      body: ListView.builder(
        itemCount: _attendees.length,
        itemBuilder: (_, i) {
          final a = _attendees[i];

          return ListTile(
            leading: CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.brandLight,
              child: Text(
                a.name[0].toUpperCase(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand,
                ),
              ),
            ),
            title: Text(
              a.name,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              a.studentId,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.greyDark),
            ),
            trailing: a.marked
                ? const Icon(Icons.check_circle, color: AppColors.success)
                : FilledButton(
                    onPressed: () => _mark(i),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Mark', style: TextStyle(fontSize: 12)),
                  ),
          );
        },
      ),
    );
  }
}
