/// Preview: Event Registrations — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewEventRegistrations extends StatelessWidget {
  const PreviewEventRegistrations({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Registrations')),
      body: ListView(
        children: const [
          _RegTile(name: 'Ahmad Razif', status: 'Registered', checkedIn: true),
          _RegTile(name: 'Sarah Lim', status: 'Registered', checkedIn: true),
          _RegTile(name: 'Raj Kumar', status: 'Registered', checkedIn: false),
          _RegTile(name: 'Wei Ling', status: 'Waitlisted', checkedIn: false),
          _RegTile(name: 'John Tan', status: 'Cancelled', checkedIn: false),
        ],
      ),
    );
  }
}

class _RegTile extends StatelessWidget {
  const _RegTile({
    required this.name,
    required this.status,
    required this.checkedIn,
  });
  final String name, status;
  final bool checkedIn;

  Color get _color => switch (status) {
    'Registered' => AppColors.success,
    'Waitlisted' => AppColors.warning,
    _ => AppColors.danger,
  };

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.brandLight,
        child: Text(
          name[0],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.brand,
          ),
        ),
      ),
      title: Text(
        name,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: _color,
              ),
            ),
          ),
          if (checkedIn) ...[
            const SizedBox(width: 6),
            const Icon(Icons.check_circle, size: 14, color: AppColors.success),
          ],
        ],
      ),
    );
  }
}
