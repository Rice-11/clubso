import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

class PreviewCreatePost extends StatefulWidget {
  const PreviewCreatePost({super.key});

  @override
  State<PreviewCreatePost> createState() => _PreviewCreatePostState();
}

class _PreviewCreatePostState extends State<PreviewCreatePost> {
  final _captionController = TextEditingController();
  String _postType = 'announcement';
  String _visibility = 'public';
  bool _isPinned = false;
  bool _hasMockImage = false;

  // Poll mock
  final List<TextEditingController> _pollControllers = [
    TextEditingController(text: 'Yes, I\'ll be there'),
    TextEditingController(text: 'Can\'t make it'),
  ];

  static const _postTypes = [
    ('announcement', 'Announcement'),
    ('update', 'Update'),
    ('gallery', 'Gallery'),
    ('poll', 'Poll'),
  ];

  @override
  void dispose() {
    _captionController.dispose();
    for (final c in _pollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Post'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Post',
              style: TextStyle(
                color: AppColors.brand,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Post type selector
            Text('Post Type', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _postTypes.map((typeEntry) {
                final isSelected = _postType == typeEntry.$1;
                return ChoiceChip(
                  label: Text(typeEntry.$2),
                  selected: isSelected,
                  onSelected: (_) => setState(() {
                    _postType = typeEntry.$1;
                    _hasMockImage = false;
                  }),
                  selectedColor: AppColors.brand,
                  backgroundColor: theme.cardColor,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.black
                        : theme.textTheme.bodyMedium?.color,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Caption
            TextField(
              controller: _captionController,
              maxLines: 6,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: _postType == 'poll'
                    ? 'Ask your question...'
                    : 'What would you like to share?',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Type-specific sections
            if (_postType == 'gallery') ...[
              _buildGallerySection(theme),
            ] else if (_postType == 'poll') ...[
              _buildPollSection(theme),
            ] else ...[
              if (_hasMockImage) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 180,
                    width: double.infinity,
                    color: AppColors.brandLight,
                    child: const Center(
                      child: Icon(
                        Icons.image_outlined,
                        size: 48,
                        color: AppColors.brandDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => setState(() => _hasMockImage = false),
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Remove image'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: () => setState(() => _hasMockImage = true),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add Image'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),

            // Visibility
            Text('Visibility', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.public,
                            size: 14,
                            color: _visibility == 'public'
                                ? AppColors.black
                                : theme.textTheme.bodyMedium?.color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Public',
                            style: TextStyle(
                              color: _visibility == 'public'
                                  ? AppColors.black
                                  : theme.textTheme.bodyMedium?.color,
                              fontWeight: _visibility == 'public'
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      selected: _visibility == 'public',
                      onSelected: (_) =>
                          setState(() => _visibility = 'public'),
                      selectedColor: AppColors.brand,
                      backgroundColor: theme.cardColor,
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.group,
                            size: 14,
                            color: _visibility == 'members'
                                ? AppColors.black
                                : theme.textTheme.bodyMedium?.color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Members only',
                            style: TextStyle(
                              color: _visibility == 'members'
                                  ? AppColors.black
                                  : theme.textTheme.bodyMedium?.color,
                              fontWeight: _visibility == 'members'
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      selected: _visibility == 'members',
                      onSelected: (_) =>
                          setState(() => _visibility = 'members'),
                      selectedColor: AppColors.brand,
                      backgroundColor: theme.cardColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Pin toggle
            Container(
              decoration: BoxDecoration(
                color: _isPinned
                    ? AppColors.brand.withValues(alpha: 0.08)
                    : theme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isPinned
                      ? AppColors.brand.withValues(alpha: 0.4)
                      : AppColors.grey,
                ),
              ),
              child: SwitchListTile(
                title: Row(
                  children: [
                    Icon(
                      _isPinned
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                      size: 18,
                      color: _isPinned
                          ? AppColors.brand
                          : AppColors.greyDark,
                    ),
                    const SizedBox(width: 8),
                    const Text('Pin this post'),
                  ],
                ),
                subtitle: const Text(
                    'Pinned posts appear at the top of the feed'),
                value: _isPinned,
                onChanged: (v) => setState(() => _isPinned = v),
                activeThumbColor: AppColors.brand,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGallerySection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Images (0/5)', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.collections_outlined),
          label: const Text('Add Photos'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPollSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Poll Options', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        ...List.generate(_pollControllers.length, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pollControllers[i],
                    decoration: InputDecoration(
                      hintText: 'Option ${i + 1}',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                if (_pollControllers.length > 2) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: AppColors.danger,
                      size: 20,
                    ),
                    onPressed: () => setState(() {
                      if (_pollControllers.length > 2) {
                        _pollControllers[i].dispose();
                        _pollControllers.removeAt(i);
                      }
                    }),
                  ),
                ],
              ],
            ),
          );
        }),
        if (_pollControllers.length < 6)
          TextButton.icon(
            onPressed: () => setState(
                () => _pollControllers.add(TextEditingController())),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Option'),
          ),
      ],
    );
  }
}
