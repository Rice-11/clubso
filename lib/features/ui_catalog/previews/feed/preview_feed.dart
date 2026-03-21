/// Static preview of [FeedScreen] — PageView with social feed + leader quick actions.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewFeed extends StatefulWidget {
  const PreviewFeed({super.key});

  @override
  State<PreviewFeed> createState() => _PreviewFeedState();
}

class _PreviewFeedState extends State<PreviewFeed> {
  final PageController _ctrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Feed'),
        centerTitle: false,
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {},
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: AppColors.danger,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('3',
                        style: TextStyle(color: AppColors.white, fontSize: 9,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          PageView(
            controller: _ctrl,
            onPageChanged: (p) => setState(() => _page = p),
            children: const [
              _FeedPage(),
              _QuickActionsPage(),
            ],
          ),
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: _page == i ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == i ? AppColors.brand : AppColors.grey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedPage extends StatelessWidget {
  const _FeedPage();

  @override
  Widget build(BuildContext context) {
    const posts = [
      (
        initial: 'T',
        club: 'Tech Society',
        time: '2h ago',
        content:
            '🎉 Annual Hackathon 2025 registration opens Monday. Teams of 3–5 welcome. Sign up now!',
        likes: '24',
        comments: '8',
      ),
      (
        initial: 'P',
        club: 'Photography Club',
        time: '4h ago',
        content:
            '📸 Golden Hour shoot highlights are up in the Moment Bucket! Check out the amazing shots from our members.',
        likes: '42',
        comments: '12',
      ),
      (
        initial: 'D',
        club: 'Debate Society',
        time: '1d ago',
        content:
            '🏆 Congratulations to our team for winning the Inter-University Debate Championship last weekend!',
        likes: '31',
        comments: '5',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: posts
          .map((p) => _MockPostCard(
                initial: p.initial,
                club: p.club,
                time: p.time,
                content: p.content,
                likes: p.likes,
                comments: p.comments,
              ))
          .toList(),
    );
  }
}

class _MockPostCard extends StatelessWidget {
  const _MockPostCard({
    required this.initial,
    required this.club,
    required this.time,
    required this.content,
    required this.likes,
    required this.comments,
  });

  final String initial, club, time, content, likes, comments;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.brandLight,
                child: Text(initial,
                    style: TextStyle(
                        color: AppColors.brand,
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(club,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(time,
                        style: TextStyle(
                            fontSize: 12, color: AppColors.greyDark)),
                  ],
                ),
              ),
              Icon(Icons.more_horiz, color: AppColors.greyDark, size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Text(content,
              style: const TextStyle(fontSize: 14, height: 1.5)),
          const SizedBox(height: 12),
          Row(
            children: [
              _ActionBtn(Icons.favorite_border, likes),
              const SizedBox(width: 16),
              _ActionBtn(Icons.chat_bubble_outline, comments),
              const SizedBox(width: 16),
              _ActionBtn(Icons.share_outlined, null),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn(this.icon, this.count);
  final IconData icon;
  final String? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.greyDark),
        if (count != null) ...[
          const SizedBox(width: 4),
          Text(count!,
              style: TextStyle(fontSize: 13, color: AppColors.greyDark)),
        ],
      ],
    );
  }
}

class _QuickActionsPage extends StatelessWidget {
  const _QuickActionsPage();

  @override
  Widget build(BuildContext context) {
    const actions = [
      (Icons.add_circle_outline, 'Create Event'),
      (Icons.inbox_outlined, 'View Applications'),
      (Icons.group_outlined, 'Club Members'),
      (Icons.bar_chart_outlined, 'Club Analytics'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Text('Quick Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: actions.map((a) {
              final (icon, label) = a;
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: AppColors.grey),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 28, color: AppColors.brand),
                    const SizedBox(height: 10),
                    Text(label,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text('← Swipe to return to feed',
              style: TextStyle(fontSize: 12, color: AppColors.greyDark)),
        ),
      ],
    );
  }
}
