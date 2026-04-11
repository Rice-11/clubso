library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../club/models/club_model.dart';
import '../../club/providers/providers.dart';
import '../models/post_model.dart';
import '../providers/social_providers.dart';
import '../widgets/pin_confirmation_sheet.dart';

// ── Catalogue chip constants ──────────────────────────────────────────────────

const _kFontFamily = 'PretendardVariable';
const _kChipRadius = BorderRadius.all(Radius.circular(8));
const _kChipPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);
const _kChipDuration = Duration(milliseconds: 220);

// ─────────────────────────────────────────────────────────────────────────────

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

  // Aspect ratio — null means "original" (default 200 px height)
  PostAspectRatio? _aspectRatio;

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

  bool get _isValid {
    final caption = _captionController.text.trim();
    if (caption.isEmpty) return false;
    if (_postType == PostType.gallery && _galleryImages.isEmpty) return false;
    if (_postType == PostType.poll) {
      final filled = _pollControllers
          .where((c) => c.text.trim().isNotEmpty)
          .length;
      if (filled < 2) return false;
    }
    return true;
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

  String _clubRestrictionMessage(ClubStatus status) => switch (status) {
    ClubStatus.inactive =>
      'This club has been deactivated. Posting is suspended.',
    ClubStatus.suspended =>
      'This club is suspended. Posting is currently unavailable.',
    ClubStatus.dissolved =>
      'This club has been dissolved. Posting is permanently disabled.',
    ClubStatus.pending =>
      'This club is pending approval. Posting is currently unavailable.',
    ClubStatus.active => '',
  };

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createPostProvider);
    final busy = state.isLoading;
    final clubAsync = ref.watch(clubDetailProvider(widget.clubId));
    final club = clubAsync.asData?.value;
    final isClubLoading = clubAsync.isLoading && club == null;
    final isClubActive = club?.status == ClubStatus.active;
    final restrictionMessage = club != null && !isClubActive
        ? _clubRestrictionMessage(club.status)
        : null;

    ref.listen(createPostProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;

    if (isClubLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      );
    }

    if (restrictionMessage != null) {
      return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          surfaceTintColor: Colors.transparent,
          title: const Text('Create Post'),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.pause_circle_outline,
                  size: 56,
                  color: AppColors.warning,
                ),
                const SizedBox(height: 12),
                Text(
                  restrictionMessage,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Create Post'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),

      // ── Pinned CTA — catalogue spec: SafeArea + fromLTRB(16,8,16,12) ──────
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppFilledButton(
            onPressed: _isValid && !busy && isClubActive ? _submit : null,
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Post'),
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Post type tags (catalogue _FChip style) ────────────────────
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: PostType.values.map((type) {
                return _FChip(
                  label: type.displayLabel,
                  selected: _postType == type,
                  onTap: () => setState(() {
                    _postType = type;
                    _selectedImage = null;
                    _galleryImages.clear();
                    // Polls have no images — clear any selected ratio.
                    if (type == PostType.poll) _aspectRatio = null;
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // ── Aspect ratio picker (hidden for poll posts) ────────────────
            if (_postType != PostType.poll) ...[
              _RatioPickerRow(
                selected: _aspectRatio,
                onSelect: (r) =>
                    setState(() => _aspectRatio = _aspectRatio == r ? null : r),
              ),
              const SizedBox(height: 14),
            ],

            // ── Content section ────────────────────────────────────────────
            _SectionCard(
              label: 'Content',
              children: [
                TextField(
                  controller: _captionController,
                  maxLines: _postType == PostType.poll ? 3 : 6,
                  maxLength: 255,
                  textInputAction: TextInputAction.newline,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: _postType == PostType.poll
                        ? 'Ask your question…'
                        : 'What would you like to share?',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    counterText: '',
                    contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  ),
                  buildCounter:
                      (
                        context, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 16, bottom: 8),
                          child: Text(
                            '$currentLength / ${maxLength ?? 255}',
                            style: TextStyle(
                              fontSize: 11,
                              color: currentLength >= 230
                                  ? AppColors.warning
                                  : AppColors.greyDark,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        );
                      },
                ),

                // ── Type-specific media sections ───────────────────────────
                if (_postType == PostType.gallery) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _GallerySection(
                    images: _galleryImages,
                    max: _maxGalleryImages,
                    aspectRatio: _aspectRatio,
                    onPick: _pickGalleryImages,
                    onRemove: (i) => setState(() => _galleryImages.removeAt(i)),
                  ),
                ] else if (_postType == PostType.poll) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  _PollSection(
                    controllers: _pollControllers,
                    onAdd: _addPollOption,
                    onRemove: _removePollOption,
                    onChanged: () => setState(() {}),
                  ),
                ] else ...[
                  // announcement / update — single image
                  if (_selectedImage != null) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _aspectRatio != null
                            ? AspectRatio(
                                aspectRatio: _aspectRatio!.ratio,
                                child: Image.file(
                                  _selectedImage!,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Image.file(
                                _selectedImage!,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _selectedImage = null),
                      icon: const Icon(Icons.close, size: 14),
                      label: const Text('Remove image'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      ),
                    ),
                  ] else ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    InkWell(
                      onTap: _pickImage,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 16,
                                color: AppColors.brandDark,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Add image (optional)',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.brandDark,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
            const SizedBox(height: 14),

            // ── Visibility section ─────────────────────────────────────────
            _SectionCard(
              label: 'Visibility',
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: PostVisibility.values.map((v) {
                      final isLast = v == PostVisibility.values.last;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: isLast ? 0 : 8),
                          child: _VisibilityChip(
                            icon: v == PostVisibility.public
                                ? Icons.public_rounded
                                : Icons.group_rounded,
                            label: v == PostVisibility.public
                                ? 'Public'
                                : 'Members only',
                            selected: _visibility == v,
                            onTap: () => setState(() => _visibility = v),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Options section (pin toggle) ───────────────────────────────
            _SectionCard(
              label: 'Options',
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                  child: Row(
                    children: [
                      Icon(
                        _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                        size: 18,
                        color: _isPinned
                            ? AppColors.brandDark
                            : AppColors.greyDark,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Pin this post',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'Pinned posts appear at the top of the feed',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.greyDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _isPinned,
                        onChanged: (v) => setState(() => _isPinned = v),
                        activeColor: AppColors.brand,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Submit ──────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final club = ref.read(clubDetailProvider(widget.clubId)).asData?.value;
    if (club != null && club.status != ClubStatus.active) {
      AppToast.showError(context, _clubRestrictionMessage(club.status));
      return;
    }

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
      await PinConfirmationSheet.show(
        context,
        clubId: widget.clubId,
        onConfirmPin: () => _doCreate(contentJson: contentJson, isPinned: true),
      );
    } else {
      await _doCreate(contentJson: contentJson, isPinned: false);
    }
  }

  Future<void> _doCreate({required bool isPinned, String? contentJson}) async {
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
          aspectRatio: _aspectRatio,
        );

    if (post != null && mounted) {
      Navigator.pop(context, post);
    }
  }
}

// ── Aspect ratio picker row ───────────────────────────────────────────────────
// Tap a chip to select; tap again to deselect (revert to original free height).

class _RatioPickerRow extends StatelessWidget {
  const _RatioPickerRow({required this.selected, required this.onSelect});

  final PostAspectRatio? selected;
  final void Function(PostAspectRatio) onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Label
        const Text(
          'RATIO',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppColors.greyDark,
            letterSpacing: 0.7,
            fontFamily: _kFontFamily,
          ),
        ),
        const SizedBox(width: 10),
        // Chips — one per ratio value
        ...PostAspectRatio.values.map((r) {
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _FChip(
              label: r.label,
              selected: selected == r,
              onTap: () => onSelect(r),
            ),
          );
        }),
      ],
    );
  }
}

// ── Catalogue _FChip — filter/selection chip ──────────────────────────────────
// Mirrors preview_chips.dart _FChip exactly: TweenAnimationBuilder, ghost text
// for stable width, FontVariation wght 400→600, brand border/text tween.

class _FChip extends StatelessWidget {
  const _FChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kChipDuration,
        builder: (context, t, _) {
          final borderColor = Color.lerp(AppColors.grey, AppColors.brand, t)!;
          final textColor = Color.lerp(
            theme.colorScheme.onSurface,
            AppColors.brandDark,
            t,
          )!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: _kChipPadding,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: _kChipRadius,
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Stack(
              children: [
                // Ghost at w600 — reserves maximum width so the container
                // never resizes during the weight transition.
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', 600)],
                    fontSize: 13,
                    color: Colors.transparent,
                  ),
                ),
                // Animated text — weight and colour both tween.
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: 13,
                    color: textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Visibility chip — icon + label, same tween pattern ───────────────────────

class _VisibilityChip extends StatelessWidget {
  const _VisibilityChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1.0 : 0.0),
        duration: _kChipDuration,
        builder: (context, t, _) {
          final borderColor = Color.lerp(AppColors.grey, AppColors.brand, t)!;
          final contentColor = Color.lerp(
            AppColors.greyDark,
            AppColors.brandDark,
            t,
          )!;
          final bgColor = Color.lerp(
            Theme.of(context).colorScheme.surface,
            AppColors.brandLight.withValues(alpha: 0.4),
            t,
          )!;
          final weight = 400.0 + 200.0 * t;

          return Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: contentColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFontFamily,
                    fontVariations: [FontVariation('wght', weight)],
                    fontSize: 12,
                    color: contentColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Section card ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.greyDark,
              letterSpacing: 0.7,
            ),
          ),
        ),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.grey),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Gallery section — Instagram-style full-width paged preview ────────────────

class _GallerySection extends StatefulWidget {
  const _GallerySection({
    required this.images,
    required this.max,
    required this.onPick,
    required this.onRemove,
    this.aspectRatio,
  });

  final List<File> images;
  final int max;
  final VoidCallback onPick;
  final void Function(int index) onRemove;
  final PostAspectRatio? aspectRatio;

  @override
  State<_GallerySection> createState() => _GallerySectionState();
}

class _GallerySectionState extends State<_GallerySection> {
  late final PageController _ctrl;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController();
  }

  @override
  void didUpdateWidget(_GallerySection old) {
    super.didUpdateWidget(old);
    // Keep _page in bounds when an image is removed.
    if (_page >= widget.images.length && widget.images.isNotEmpty) {
      _page = widget.images.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_ctrl.hasClients) _ctrl.jumpToPage(_page);
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // Effective display ratio: user pick → A4 default for gallery.
  double get _ratio => widget.aspectRatio?.ratio ?? (210.0 / 297.0);

  @override
  Widget build(BuildContext context) {
    // ── Empty state ────────────────────────────────────────────────────────
    if (widget.images.isEmpty) {
      return InkWell(
        onTap: widget.onPick,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 22),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 16,
                  color: AppColors.brandDark,
                ),
                SizedBox(width: 6),
                Text(
                  'Add Photos',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.brandDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // ── Full-width paged preview ───────────────────────────────────────────
    return Column(
      children: [
        // Slide viewer
        Stack(
          children: [
            AspectRatio(
              aspectRatio: _ratio,
              child: PageView.builder(
                controller: _ctrl,
                itemCount: widget.images.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(widget.images[i], fit: BoxFit.cover),
                    // Per-slide remove button
                    Positioned(
                      top: 10,
                      right: 10,
                      child: GestureDetector(
                        onTap: () => widget.onRemove(i),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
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
            // "n / total" counter badge
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_page + 1} / ${widget.images.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: _kFontFamily,
                  ),
                ),
              ),
            ),
          ],
        ),

        // Dot indicators (only when >1 image)
        if (widget.images.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.images.length, (i) {
              final active = i == _page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? AppColors.brand : AppColors.grey,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
          const SizedBox(height: 4),
        ],

        // Add more / max reached footer
        const Divider(height: 1, indent: 16, endIndent: 16),
        if (widget.images.length < widget.max)
          InkWell(
            onTap: widget.onPick,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 16,
                      color: AppColors.brandDark,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Add More  (${widget.images.length} / ${widget.max})',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.brandDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Text(
              'Maximum 5 images reached.',
              style: TextStyle(fontSize: 12, color: AppColors.greyDark),
            ),
          ),
      ],
    );
  }
}

// ── Poll section ──────────────────────────────────────────────────────────────

class _PollSection extends StatelessWidget {
  const _PollSection({
    required this.controllers,
    required this.onAdd,
    required this.onRemove,
    required this.onChanged,
  });

  final List<TextEditingController> controllers;
  final VoidCallback onAdd;
  final void Function(int index) onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(controllers.length, (i) {
          return Column(
            children: [
              if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.brandLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: controllers[i],
                        onChanged: (_) => onChanged(),
                        decoration: InputDecoration(
                          hintText: 'Option ${i + 1}',
                          hintStyle: const TextStyle(fontSize: 13),
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    if (controllers.length > 2)
                      IconButton(
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          size: 18,
                          color: AppColors.danger,
                        ),
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                        onPressed: () => onRemove(i),
                      ),
                  ],
                ),
              ),
            ],
          );
        }),
        if (controllers.length < 6) ...[
          const Divider(height: 1, indent: 16, endIndent: 16),
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 14),
            label: const Text('Add option'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.brandDark,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ],
      ],
    );
  }
}
