import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// Mock comment data
const _kComments = [
  {
    'id': '1',
    'content':
        'This event sounds amazing! Can\'t wait to join. See you all there!',
    'author': 'Ali Rahman',
    'date': '12 Mar',
    'isHidden': false,
  },
  {
    'id': '2',
    'content': 'Great work by the committee. Really well organised event.',
    'author': 'Siti Nadia',
    'date': '12 Mar',
    'isHidden': false,
  },
  {
    'id': '3',
    'content': 'Why was my registration cancelled without notice??',
    'author': 'Kumar S.',
    'date': '13 Mar',
    'isHidden': true,
  },
  {
    'id': '4',
    'content': 'Looking forward to the networking session after the talk.',
    'author': 'Wei Xin',
    'date': '13 Mar',
    'isHidden': false,
  },
  {
    'id': '5',
    'content': 'Will there be refreshments provided? Asking for a friend.',
    'author': 'Priya K.',
    'date': '14 Mar',
    'isHidden': false,
  },
];

class PreviewCommentModeration extends StatefulWidget {
  const PreviewCommentModeration({super.key});

  @override
  State<PreviewCommentModeration> createState() =>
      _PreviewCommentModerationState();
}

class _PreviewCommentModerationState extends State<PreviewCommentModeration> {
  late List<Map<String, dynamic>> _comments;

  @override
  void initState() {
    super.initState();
    _comments = _kComments
        .map((c) => Map<String, dynamic>.from(c))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Comment Moderation'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _comments.length,
        separatorBuilder: (_, _) => Divider(color: AppColors.grey),
        itemBuilder: (context, index) {
          final comment = _comments[index];
          final isHidden = comment['isHidden'] as bool;

          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              comment['content'] as String,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${comment['author']} · ${comment['date']}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            trailing: isHidden
                ? Chip(
                    label: const Text('Hidden'),
                    backgroundColor:
                        AppColors.danger.withValues(alpha: 0.1),
                    labelStyle:
                        const TextStyle(color: AppColors.danger),
                  )
                : TextButton(
                    onPressed: () => setState(() {
                      _comments[index] = {
                        ...comment,
                        'isHidden': true,
                      };
                    }),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    child: const Text('Hide'),
                  ),
          );
        },
      ),
    );
  }
}
