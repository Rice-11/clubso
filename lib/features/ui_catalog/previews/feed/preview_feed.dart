/// Preview: Feed (Home Tab) — static replica with mock posts.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewFeed extends StatelessWidget {
  const PreviewFeed({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Preview: Feed'),
          centerTitle: false,
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'Tech Society'),
              Tab(text: 'Photography Club'),
            ],
          ),
          actions: [
            IconButton(
              icon: Badge(
                label: Text('3'),
                child: const Icon(Icons.notifications_outlined),
              ),
              onPressed: () {},
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: const [
            _MockPostCard(
              clubName: 'Tech Society',
              clubInitial: 'T',
              timeAgo: '2h ago',
              content:
                  '🎉 Excited to announce our Annual Hackathon 2024! Registration opens next Monday. Teams of 3-5 members welcome.',
              likes: 24,
              comments: 8,
            ),
            _MockPostCard(
              clubName: 'Photography Club',
              clubInitial: 'P',
              timeAgo: '5h ago',
              content:
                  '📸 Highlights from last week\'s Golden Hour shoot! Check out the moment bucket for all the amazing shots taken by our members.',
              likes: 42,
              comments: 12,
            ),
            _MockPostCard(
              clubName: 'Debate Society',
              clubInitial: 'D',
              timeAgo: '1d ago',
              content:
                  'Congratulations to our team for winning the inter-university debate championship! 🏆 Special thanks to all members who supported us.',
              likes: 67,
              comments: 23,
            ),
          ],
        ),
      ),
    );
  }
}

class _MockPostCard extends StatelessWidget {
  const _MockPostCard({
    required this.clubName,
    required this.clubInitial,
    required this.timeAgo,
    required this.content,
    required this.likes,
    required this.comments,
  });

  final String clubName;
  final String clubInitial;
  final String timeAgo;
  final String content;
  final int likes;
  final int comments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.brandLight,
                  child: Text(
                    clubInitial,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.brand,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clubName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        timeAgo,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert, size: 18),
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(content, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            // Actions
            Row(
              children: [
                Icon(
                  Icons.favorite_border,
                  size: 18,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  '$likes',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.greyDark,
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.chat_bubble_outline,
                  size: 18,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 4),
                Text(
                  '$comments',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.greyDark,
                  ),
                ),
                const Spacer(),
                Icon(Icons.share_outlined, size: 18, color: AppColors.greyDark),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
