library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/post_model.dart';
import '../providers/social_providers.dart';

class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({
    required this.clubId,
    required this.profileId,
    required this.universityId,
    super.key,
  });

  final String clubId;
  final String profileId;
  final String universityId;

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _captionController = TextEditingController();
  PostType _postType = PostType.announcement;
  PostVisibility _visibility = PostVisibility.public;
  File? _selectedImage;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null && mounted) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createPostProvider);
    final theme = Theme.of(context);

    ref.listen(createPostProvider, (prev, next) {
      if (next.errorMessage != null && next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Post'),
        actions: [
          TextButton(
            onPressed: state.isLoading ? null : _submit,
            child: state.isLoading
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text('Post',
                    style: TextStyle(
                        color: AppColors.brand, fontWeight: FontWeight.bold)),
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
              children: PostType.values.map((type) {
                final isSelected = _postType == type;
                return ChoiceChip(
                  label: Text(type.displayLabel),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _postType = type),
                  selectedColor: AppColors.brand,
                  backgroundColor: theme.cardColor,
                  labelStyle: TextStyle(
                    color: isSelected ? AppColors.black : theme.textTheme.bodyMedium?.color,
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
                hintText: 'What would you like to share?',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),

            // Image
            if (_selectedImage != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  _selectedImage!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => setState(() => _selectedImage = null),
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Remove image'),
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger),
              ),
            ] else
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Add Image'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            const SizedBox(height: 16),

            // Visibility
            Text('Visibility', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: PostVisibility.values.map((v) {
                final isSelected = _visibility == v;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            v == PostVisibility.public
                                ? Icons.public
                                : Icons.group,
                            size: 14,
                            color: isSelected ? AppColors.black : theme.textTheme.bodyMedium?.color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            v == PostVisibility.public ? 'Public' : 'Members only',
                            style: TextStyle(
                              color: isSelected ? AppColors.black : theme.textTheme.bodyMedium?.color,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _visibility = v),
                      selectedColor: AppColors.brand,
                      backgroundColor: theme.cardColor,
                    ),
                  ),
                );
              }).toList(),
            ),

          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final caption = _captionController.text.trim();
    if (caption.isEmpty) {
      AppToast.showInfo(context, 'Please write something');
      return;
    }

    final post = await ref.read(createPostProvider.notifier).create(
          clubId: widget.clubId,
          postedById: widget.profileId,
          universityId: widget.universityId,
          postType: _postType,
          caption: caption,
          visibility: _visibility,
          imageFile: _selectedImage,
        );

    if (post != null && mounted) {
      Navigator.pop(context, post);
    }
  }
}
