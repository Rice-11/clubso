/// Preview: Create Post — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewCreatePost extends StatelessWidget {
  const PreviewCreatePost({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview: Create Post'),
        actions: [
          FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            child: const Text('Post'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Club selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.brandLight,
                  child: const Text(
                    'T',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.brand,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Tech Society',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.arrow_drop_down, color: AppColors.greyDark),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Post type selector
          Row(
            children: [
              _TypeChip(label: 'Announcement', selected: true),
              const SizedBox(width: 8),
              _TypeChip(label: 'Update', selected: false),
            ],
          ),
          const SizedBox(height: 16),

          // Title
          TextFormField(
            decoration: InputDecoration(
              labelText: 'Title',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Content
          TextFormField(
            maxLines: 8,
            minLines: 5,
            decoration: InputDecoration(
              labelText: 'Content',
              hintText: 'What\'s happening in your club?',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),

          // Image picker
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.image_outlined),
            label: const Text('Add Image'),
          ),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.selected});
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.brandLight,
      onSelected: (_) {},
    );
  }
}
