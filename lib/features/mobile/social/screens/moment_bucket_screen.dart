library;

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../event/repositories/event_repository.dart';
import '../models/moment_bucket_model.dart';

class MomentBucketScreen extends ConsumerStatefulWidget {
  const MomentBucketScreen({
    required this.eventId,
    required this.eventTitle,
    required this.profileId,
    required this.isLeader,
    required this.isCheckedIn,
    required this.eventEndTime,
    super.key,
  });

  final String eventId;
  final String eventTitle;
  final String profileId;
  final bool isLeader;
  final bool isCheckedIn;
  final DateTime eventEndTime;

  @override
  ConsumerState<MomentBucketScreen> createState() => _MomentBucketScreenState();
}

class _MomentBucketScreenState extends ConsumerState<MomentBucketScreen> {
  MomentBucketModel? _bucket;
  bool _isLoading = true;
  bool _isUploading = false;
  bool _isToggling = false;

  @override
  void initState() {
    super.initState();
    _loadBucket();
  }

  Future<void> _loadBucket() async {
    setState(() => _isLoading = true);
    try {
      final raw = await EventRepository.instance.getMomentBucket(
        widget.eventId,
      );
      setState(
        () => _bucket = raw != null ? MomentBucketModel.fromJson(raw) : null,
      );
    } catch (_) {
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Whether the 1-week upload window is still open (spec S9).
  bool get _isUploadWindowOpen {
    final deadline = widget.eventEndTime.add(const Duration(days: 7));
    return DateTime.now().isBefore(deadline);
  }

  Future<void> _enableBucket() async {
    setState(() => _isToggling = true);
    try {
      await EventRepository.instance.createMomentBucket(
        eventId: widget.eventId,
        createdById: widget.profileId,
      );
      await _loadBucket();
      if (mounted) AppToast.showSuccess(context, 'Moments enabled!');
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed to enable Moments.');
    } finally {
      setState(() => _isToggling = false);
    }
  }

  Future<void> _toggleBucket(bool value) async {
    if (_bucket == null) return;
    setState(() => _isToggling = true);
    try {
      await EventRepository.instance.toggleMomentBucket(_bucket!.id, value);
      await _loadBucket();
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed to update Moments.');
    } finally {
      setState(() => _isToggling = false);
    }
  }

  Future<void> _uploadPhoto() async {
    if (_bucket == null) return;

    // S7: enforce 2-photo limit
    final count = await EventRepository.instance.getUserMomentCount(
      momentBucketId: _bucket!.id,
      uploadedById: widget.profileId,
    );
    if (count >= AppConstants.maxPhotosPerUserPerEvent) {
      if (mounted) {
        AppToast.showInfo(
          context,
          'You can only upload ${AppConstants.maxPhotosPerUserPerEvent} photos per event.',
        );
      }
      return;
    }

    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (file == null || !mounted) return;

    setState(() => _isUploading = true);
    try {
      await EventRepository.instance.uploadMoment(
        momentBucketId: _bucket!.id,
        uploadedById: widget.profileId,
        file: File(file.path),
      );
      await _loadBucket();
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed to upload photo.');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _deletePhoto(MomentPhotoModel photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this photo?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await EventRepository.instance.deleteMoment(
        photoId: photo.id,
        photoUrl: photo.photoUrl,
      );
      await _loadBucket();
      if (mounted) AppToast.showSuccess(context, 'Photo deleted.');
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed to delete photo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // S6: non-checked-in, non-leader sees a locked state
    if (!widget.isCheckedIn && !widget.isLeader) {
      return Scaffold(
        appBar: AppBar(title: Text('Moments · ${widget.eventTitle}')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 64, color: AppColors.grey),
              const SizedBox(height: 16),
              Text(
                'Check in to view Moments',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Only checked-in attendees can see event photos.'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Moments · ${widget.eventTitle}')),
      floatingActionButton: _buildFab(),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
          : _buildBody(theme),
    );
  }

  Widget? _buildFab() {
    // Only show if bucket exists + enabled + window open
    if (_bucket == null || !_bucket!.isEnabled || !_isUploadWindowOpen) {
      return null;
    }
    return FloatingActionButton(
      onPressed: _isUploading ? null : _uploadPhoto,
      backgroundColor: AppColors.brand,
      child: _isUploading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.black),
              ),
            )
          : const Icon(Icons.add_photo_alternate, color: AppColors.black),
    );
  }

  Widget _buildBody(ThemeData theme) {
    // Bucket not yet created
    if (_bucket == null) {
      if (widget.isLeader) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.photo_album_outlined, size: 64, color: AppColors.grey),
              const SizedBox(height: 16),
              Text(
                'Moments not enabled',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Enable Moments so attendees can share photos.'),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isToggling ? null : _enableBucket,
                icon: const Icon(Icons.photo_library),
                label: const Text('Enable Moments'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                ),
              ),
            ],
          ),
        );
      }
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_library_outlined, size: 64, color: AppColors.grey),
            const SizedBox(height: 16),
            Text(
              'Moments not yet enabled by your club',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      );
    }

    // Bucket exists but disabled
    if (!_bucket!.isEnabled) {
      return Column(
        children: [
          if (widget.isLeader) _buildLeaderToggle(),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 64,
                    color: AppColors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.isLeader
                        ? 'Moments are disabled'
                        : 'Moments have been disabled',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // Normal state: bucket enabled
    final photos = _bucket!.photos;
    return Column(
      children: [
        if (widget.isLeader) _buildLeaderToggle(),
        if (!_isUploadWindowOpen)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.grey.withValues(alpha: 0.15),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_clock,
                  size: 14,
                  color: AppColors.greyDark,
                ),
                const SizedBox(width: 6),
                Text(
                  'Upload window closed (7 days after event)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: photos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        size: 64,
                        color: AppColors.grey,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No photos yet',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                      if (_isUploadWindowOpen) ...[
                        const SizedBox(height: 8),
                        const Text('Tap + to add the first photo'),
                      ],
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                  ),
                  itemCount: photos.length,
                  itemBuilder: (context, index) {
                    final photo = photos[index];
                    // Leaders can delete any photo; students only their own (S8)
                    final canDelete =
                        widget.isLeader ||
                        photo.uploadedById == widget.profileId;

                    return GestureDetector(
                      onLongPress: canDelete ? () => _deletePhoto(photo) : null,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: photo.photoUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, _) =>
                              Container(color: AppColors.grey),
                          errorWidget: (_, _, _) => Container(
                            color: AppColors.grey,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildLeaderToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Moments enabled',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          _isToggling
              ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Switch(
                  value: _bucket?.isEnabled ?? false,
                  onChanged: _toggleBucket,
                  activeThumbColor: AppColors.brand,
                ),
        ],
      ),
    );
  }
}
