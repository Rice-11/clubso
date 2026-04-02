library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/post_model.dart';
import '../providers/social_providers.dart';
import '../widgets/pin_confirmation_sheet.dart';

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
  bool _isPinned = false;

  // Single image (announcement / update)
  File? _selectedImage;

  // Gallery images (gallery type)
  final List<File> _galleryImages = [];
  static const _maxGalleryImages = 5;

  // Poll options (poll type)
  final List<TextEditingController> _pollControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void dispose() {
    _captionController.dispose();
    for (final c in _pollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  Future<void> _pickGalleryImages() async {
    final remaining = _maxGalleryImages - _galleryImages.length;
    if (remaining <= 0) {
      AppToast.showInfo(context, 'Maximum $_maxGalleryImages images');
      return;
    }
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      limit: remaining,
    );
    if (picked.isNotEmpty && mounted) {
      setState(() {
        for (final p in picked) {
          if (_galleryImages.length < _maxGalleryImages) {
            _galleryImages.add(File(p.path));
          }
        }
      });
    }
  }

  void _addPollOption() {
    if (_pollControllers.length >= 6) return;
    setState(() => _pollControllers.add(TextEditingController()));
  }

  void _removePollOption(int index) {
    if (_pollControllers.length <= 2) return;
    setState(() {
      _pollControllers[index].dispose();
      _pollControllers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createPostProvider);
    final theme = Theme.of(context);

    ref.listen(createPostProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Post'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton(
            onPressed: state.isLoading ? null : _submit,
            child: state.isLoading
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    'Post',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: state.isLoading
                          ? AppColors.grey
                          : AppColors.brand,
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
              children: PostType.values.map((type) {
                final isSelected = _postType == type;
                return ChoiceChip(
                  label: Text(type.displayLabel),
                  selected: isSelected,
                  onSelected: (_) => setState(() {
                    _postType = type;
                    // Reset type-specific state
                    _selectedImage = null;
                    _galleryImages.clear();
                  }),
                  selectedColor: AppColors.brand,
                  backgroundColor: theme.cardColor,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.black
                        : theme.textTheme.bodyMedium?.color,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Caption with 255-char limit
            TextField(
              controller: _captionController,
              maxLines: 6,
              maxLength: 255,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: _postType == PostType.poll
                    ? 'Ask your question...'
                    : 'What would you like to share?',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              buildCounter: (context,
                  {required currentLength,
                  required isFocused,
                  maxLength}) {
                return Text(
                  '$currentLength/$maxLength',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: currentLength >= 230
                        ? AppColors.warning
                        : AppColors.greyDark,
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // ── Type-specific sections ──────────────────────────

            // Gallery: multi-image picker
            if (_postType == PostType.gallery) ...[
              _buildGallerySection(theme),
            ]
            // Poll: options builder
            else if (_postType == PostType.poll) ...[
              _buildPollSection(theme),
            ]
            // Default (announcement/update): single image
            else ...[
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
                    foregroundColor: AppColors.danger,
                  ),
                ),
              ] else
                OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add Image'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    shape: const StadiumBorder(),
                  ),
                ),
            ],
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
                            color: isSelected
                                ? AppColors.black
                                : theme.textTheme.bodyMedium?.color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            v == PostVisibility.public
                                ? 'Public'
                                : 'Members only',
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.black
                                  : theme.textTheme.bodyMedium?.color,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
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
                      _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 18,
                      color: _isPinned ? AppColors.brand : AppColors.greyDark,
                    ),
                    const SizedBox(width: 8),
                    const Text('Pin this post'),
                  ],
                ),
                subtitle: const Text('Pinned posts appear at the top of the feed'),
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

  // ── Gallery section ─────────────────────────────────────────────────────

  Widget _buildGallerySection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Images (${_galleryImages.length}/$_maxGalleryImages)',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        if (_galleryImages.isNotEmpty) ...[
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _galleryImages.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      _galleryImages[i],
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () => setState(() => _galleryImages.removeAt(i)),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (_galleryImages.length < _maxGalleryImages)
          OutlinedButton.icon(
            onPressed: _pickGalleryImages,
            icon: const Icon(Icons.collections_outlined),
            label: Text(
              _galleryImages.isEmpty ? 'Add Photos' : 'Add More Photos',
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              shape: const StadiumBorder(),
            ),
          ),
      ],
    );
  }

  // ── Poll section ────────────────────────────────────────────────────────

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
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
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
                    onPressed: () => _removePollOption(i),
                  ),
                ],
              ],
            ),
          );
        }),
        if (_pollControllers.length < 6)
          TextButton.icon(
            onPressed: _addPollOption,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Option'),
          ),
      ],
    );
  }

  // ── Submit ──────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final caption = _captionController.text.trim();
    if (caption.isEmpty) {
      AppToast.showInfo(context, 'Please write something');
      return;
    }

    if (_postType == PostType.gallery && _galleryImages.isEmpty) {
      AppToast.showInfo(context, 'Add at least one photo for a gallery post');
      return;
    }

    String? contentJson;
    if (_postType == PostType.poll) {
      final options = _pollControllers
          .map((c) => c.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      if (options.length < 2) {
        AppToast.showInfo(context, 'Add at least 2 poll options');
        return;
      }
      contentJson = jsonEncode({
        'options': options.map((t) => {'text': t, 'votes': 0}).toList(),
      });
    }

    if (_isPinned) {
      // Show the pin confirmation sheet so existing pins can be managed.
      await PinConfirmationSheet.show(
        context,
        clubId: widget.clubId,
        onConfirmPin: () => _doCreate(contentJson: contentJson, isPinned: true),
      );
    } else {
      await _doCreate(contentJson: contentJson, isPinned: false);
    }
  }

  Future<void> _doCreate({
    required bool isPinned,
    String? contentJson,
  }) async {
    final caption = _captionController.text.trim();
    final post = await ref
        .read(createPostProvider.notifier)
        .create(
          clubId: widget.clubId,
          postedById: widget.profileId,
          universityId: widget.universityId,
          postType: _postType,
          caption: caption,
          visibility: _visibility,
          imageFile: _postType != PostType.gallery ? _selectedImage : null,
          galleryFiles: _postType == PostType.gallery ? _galleryImages : null,
          contentJson: contentJson,
          isPinned: isPinned,
        );

    if (post != null && mounted) {
      Navigator.pop(context, post);
    }
  }
}
