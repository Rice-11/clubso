/// Preview of the Pin Confirmation sheet shown when a club leader pins a post.
///
/// Shows the currently pinned posts with remove buttons, and a Proceed CTA.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewPinConfirmationSheet extends StatefulWidget {
  const PreviewPinConfirmationSheet({super.key});

  @override
  State<PreviewPinConfirmationSheet> createState() =>
      _PreviewPinConfirmationSheetState();
}

class _PreviewPinConfirmationSheetState
    extends State<PreviewPinConfirmationSheet> {
  final List<String> _pinned = [
    '📢 Welcome back everyone! Semester 2 kicks off next Monday — check the event page for orientation details.',
    '🏆 Congratulations to our hackathon team — 1st place at TARUMT Tech Fest 2025!',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Pin Confirmation Sheet'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Faded feed background
          Opacity(
            opacity: 0.15,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.grey,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.grey,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ],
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
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.of(context).padding.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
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

                  // Title
                  Row(
                    children: [
                      const Icon(
                        Icons.push_pin,
                        size: 18,
                        color: AppColors.brand,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Pin Post',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pinned posts appear at the top of the club feed.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Pinned posts list
                  if (_pinned.isNotEmpty) ...[
                    Text(
                      'Currently pinned — tap Remove to unpin:',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.greyDark,
                          ),
                    ),
                    const SizedBox(height: 6),
                    for (int i = 0; i < _pinned.length; i++)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.push_pin,
                          size: 16,
                          color: AppColors.brand,
                        ),
                        title: Text(
                          _pinned[i],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        trailing: TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => setState(
                            () => _pinned.removeAt(i),
                          ),
                          child: const Text('Remove'),
                        ),
                      ),
                    const Divider(height: 24),
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'No posts are currently pinned.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: AppColors.greyDark),
                      ),
                    ),

                  // CTA
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {},
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                        foregroundColor: AppColors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Proceed',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
