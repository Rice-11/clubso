/// "Sheet in context" preview of the Comment Sheet.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewCommentSheet extends StatelessWidget {
  const PreviewCommentSheet({super.key});

  static const _comments = [
    (initial: 'S', name: 'Sarah Lim', time: '2h', text: 'This sounds amazing! Looking forward to it 🎉'),
    (initial: 'R', name: 'Raj Kumar', time: '3h', text: 'Will there be food? Asking for a friend 😂'),
    (initial: 'W', name: 'Wei Ling', time: '4h', text: 'Count me in! Already submitted my registration.'),
    (initial: 'J', name: 'John Tan', time: '1d', text: 'Great initiative by the club. Highly recommend everyone join!'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Comment Sheet'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Faded post card background
          Opacity(
            opacity: 0.2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          // Sheet
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _MockCommentSheet(),
          ),
        ],
      ),
    );
  }
}

class _MockCommentSheet extends StatelessWidget {
  const _MockCommentSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 500,
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
              blurRadius: 24,
              color: Color(0x1F000000),
              offset: Offset(0, -4)),
        ],
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Text('Comments (4)',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const Spacer(),
                Icon(Icons.close, color: AppColors.greyDark, size: 20),
              ],
            ),
          ),
          Divider(color: AppColors.grey, height: 1),
          // Comment list
          Expanded(
            child: ListView.builder(
              itemCount: PreviewCommentSheet._comments.length,
              itemBuilder: (context, i) {
                final c = PreviewCommentSheet._comments[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.brandLight,
                        child: Text(c.initial,
                            style: TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.w700,
                                fontSize: 12)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(c.name,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(width: 6),
                                Text('${c.time} ago',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.greyDark)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(c.text,
                                style: const TextStyle(
                                    fontSize: 14, height: 1.4)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Input bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              border: Border(top: BorderSide(color: AppColors.grey)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.brand,
                  child: Text('A',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Write a comment…',
                      hintStyle: TextStyle(
                          color: AppColors.greyDark.withValues(alpha: 0.7),
                          fontSize: 14),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            BorderSide(color: AppColors.grey.withValues(alpha: 0.5)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            BorderSide(color: AppColors.grey.withValues(alpha: 0.5)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.send_rounded),
                  color: AppColors.brand,
                  iconSize: 22,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
