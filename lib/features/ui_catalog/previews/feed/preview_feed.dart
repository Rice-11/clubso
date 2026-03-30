import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

const _kPosts = [
  {
    'author': 'CS Society',
    'time': '2h ago',
    'text': 'Join us this Saturday for the Annual Hackathon!',
    'likes': 24,
    'comments': 8,
    'type': 'announcement',
    'pinned': true,
  },
  {
    'author': 'Drama Club',
    'time': '5h ago',
    'text':
        'Registration is now open for our year-end musical. Limited seats — apply now!',
    'likes': 41,
    'comments': 13,
    'type': 'update',
    'pinned': false,
  },
  {
    'author': 'Photography Club',
    'time': '1d ago',
    'text':
        'Check out the highlights from our campus nature walk last weekend.',
    'likes': 67,
    'comments': 22,
    'type': 'gallery',
    'pinned': false,
  },
];

const _kHeaderPillHeight = 52.0;
const _kHeaderPillMargin = 28.0;
const _kHeaderTopGap = 10.0;

class PreviewFeed extends StatefulWidget {
  const PreviewFeed({super.key});

  @override
  State<PreviewFeed> createState() => _PreviewFeedState();
}

class _PreviewFeedState extends State<PreviewFeed> {
  int _currentPage = 0;
  final _pageController = PageController();

  static const _pages = ['Main Feed', 'CS Society', 'Drama Club'];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  double _headerContentInset(BuildContext context) {
    return MediaQuery.of(context).padding.top +
        _kHeaderTopGap +
        _kHeaderPillHeight +
        _kHeaderTopGap;
  }

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final scrimColor = Theme.of(context).scaffoldBackgroundColor;

    final body = PageView(
      controller: _pageController,
      onPageChanged: (i) => setState(() => _currentPage = i),
      children: [
        _MainFeedPage(topInset: _headerContentInset(context)),
        _ClubFeedPage(
          clubName: 'CS Society',
          topInset: _headerContentInset(context),
        ),
        _ClubFeedPage(
          clubName: 'Drama Club',
          topInset: _headerContentInset(context),
        ),
      ],
    );

    final statusBarScrim = IgnorePointer(
      child: Container(
        height: statusBarHeight + _kHeaderTopGap,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              scrimColor,
              scrimColor.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          body,
          Positioned(
            top: statusBarHeight + _kHeaderTopGap,
            left: _kHeaderPillMargin,
            right: _kHeaderPillMargin,
            child: _buildGlassHeader(context),
          ),
          Positioned(top: 0, left: 0, right: 0, child: statusBarScrim),
        ],
      ),
    );
  }

  Widget _buildGlassHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barColor = isDark
        ? const Color(0xFF9E9E9E).withValues(alpha: 0.40)
        : Colors.white.withValues(alpha: 0.72);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.35)
        : Colors.black.withValues(alpha: 0.08);

    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: _kHeaderPillHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: borderColor, width: 0.8),
          ),
          child: Row(
            children: [
              const SizedBox(width: 48),
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: _showFeedPicker,
                    child: Text(
                      _pages[_currentPage],
                      style:
                          Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 48,
                child: Center(
                  child: IconButton(
                    icon: Badge(
                      label: const Text('3'),
                      isLabelVisible: true,
                      child: const Icon(Icons.notifications_outlined),
                    ),
                    onPressed: () {},
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFeedPicker() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.grey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 4),
          ..._pages.asMap().entries.map(
                (e) => ListTile(
                  leading: Icon(
                    e.key == 0
                        ? Icons.dynamic_feed_outlined
                        : Icons.groups_outlined,
                  ),
                  title: Text(e.value),
                  selected: e.key == _currentPage,
                  selectedColor: AppColors.brand,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pageController.animateToPage(
                      e.key,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                    );
                  },
                ),
              ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }
}

// ── Main feed page ─────────────────────────────────────────────────────────

class _MainFeedPage extends StatelessWidget {
  const _MainFeedPage({required this.topInset});

  final double topInset;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.only(top: topInset, bottom: 120),
      itemCount: _kPosts.length,
      itemBuilder: (context, index) => _PostCard(post: _kPosts[index]),
    );
  }
}

// ── Per-club feed page ─────────────────────────────────────────────────────

class _ClubFeedPage extends StatelessWidget {
  const _ClubFeedPage({
    required this.clubName,
    required this.topInset,
  });

  final String clubName;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final clubPosts =
        _kPosts.where((p) => p['author'] == clubName).toList();

    if (clubPosts.isEmpty) {
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(top: topInset),
            sliver: SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.article_outlined,
                      size: 64,
                      color: AppColors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No posts yet',
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(color: AppColors.greyDark),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: EdgeInsets.only(top: topInset, bottom: 120),
      itemCount: clubPosts.length,
      itemBuilder: (context, index) => _PostCard(post: clubPosts[index]),
    );
  }
}

// ── Post card ───────────────────────────────────────────────────────────────

class _PostCard extends StatefulWidget {
  const _PostCard({required this.post});

  final Map<String, dynamic> post;

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  late int _likes;
  bool _liked = false;

  @override
  void initState() {
    super.initState();
    _likes = widget.post['likes'] as int;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPinned = widget.post['pinned'] == true;
    final type = widget.post['type'] as String;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.brandLight,
                  child: Text(
                    (widget.post['author'] as String)[0],
                    style: const TextStyle(
                      color: AppColors.brandDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.post['author'] as String,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        widget.post['time'] as String,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.greyDark),
                      ),
                    ],
                  ),
                ),
                if (isPinned)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Icon(
                      Icons.push_pin,
                      size: 16,
                      color: AppColors.brand,
                    ),
                  ),
                _TypeBadge(type: type),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              widget.post['text'] as String,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          if (type == 'gallery')
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 160,
                  color: AppColors.grey.withValues(alpha: 0.4),
                  child: const Center(
                    child: Icon(
                      Icons.photo_library_outlined,
                      size: 40,
                      color: AppColors.greyDark,
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    _liked ? Icons.favorite : Icons.favorite_border,
                    color: _liked ? AppColors.danger : null,
                    size: 20,
                  ),
                  onPressed: () => setState(() {
                    _liked = !_liked;
                    _likes += _liked ? 1 : -1;
                  }),
                ),
                Text('$_likes', style: theme.textTheme.bodySmall),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline, size: 20),
                  onPressed: () {},
                ),
                Text(
                  '${widget.post['comments']}',
                  style: theme.textTheme.bodySmall,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 20),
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

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});

  final String type;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (type) {
      'announcement' => ('Announcement', AppColors.brand),
      'update' => ('Update', AppColors.info),
      'gallery' => ('Gallery', AppColors.award),
      'poll' => ('Poll', const Color(0xFF7B2FBE)),
      _ => ('Post', AppColors.greyDark),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
