/// Preview of the Waitlist sheet shown on the Event Detail screen.
///
/// Displays all students on the waitlist with their positions.
/// The current user's row is highlighted in brand green.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

const _kWaitlist = [
  (name: 'Ahmad Haziq', position: 1, isMe: false),
  (name: 'Priya Nair', position: 2, isMe: false),
  (name: 'You (Alex Tan)', position: 3, isMe: true),
  (name: 'Wei Lun Ong', position: 4, isMe: false),
  (name: 'Siti Rahmah', position: 5, isMe: false),
];

class PreviewWaitlistSheet extends StatelessWidget {
  const PreviewWaitlistSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Waitlist Sheet'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Faded event card background
          Opacity(
            opacity: 0.15,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          // Sheet
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 24,
                    color: Color(0x1F000000),
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.people_outline,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Waitlist',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${_kWaitlist.length} waiting',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 24),
                    for (final entry in _kWaitlist)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: entry.isMe
                              ? AppColors.brand.withValues(alpha: 0.2)
                              : AppColors.warning.withValues(alpha: 0.15),
                          child: Text(
                            '${entry.position}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: entry.isMe
                                  ? AppColors.brand
                                  : AppColors.warning,
                            ),
                          ),
                        ),
                        title: Text(
                          entry.name,
                          style: entry.isMe
                              ? const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand,
                                )
                              : null,
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (entry.isMe
                                    ? AppColors.brand
                                    : AppColors.warning)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '#${entry.position}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: entry.isMe
                                  ? AppColors.brand
                                  : AppColors.warning,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
