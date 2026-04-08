library;

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../event/repositories/event_repository.dart';
import '../models/moment_bucket_model.dart';

class MomentBucketScreen extends ConsumerStatefulWidget {
  const MomentBucketScreen({
    required this.eventId,
    required this.eventTitle,
    required this.profileId,
    required this.isLeader,
    required this.isAttended,
    required this.eventStartTime,
    required this.eventEndTime,
    super.key,
  });

  final String eventId;
  final String eventTitle;
  final String profileId;

  /// True if the current user is a club leader / committee member.
  final bool isLeader;

  /// True if the current user has been marked as present (status == attended).
  final bool isAttended;

  /// Effective event start time (delay-adjusted).
  final DateTime eventStartTime;

  /// Effective event end time (delay-adjusted).
  final DateTime eventEndTime;

  @override
  ConsumerState<MomentBucketScreen> createState() => _MomentBucketScreenState();
}

class _MomentBucketScreenState extends ConsumerState<MomentBucketScreen> {
  MomentBucketModel? _bucket;
  bool _isLoading = true;
  bool _isUploading = false;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _loadBucket();
  }

  /// True while the event is currently running — the only window for uploads.
  bool get _isEventOngoing {
    final now = DateTime.now();
    return !now.isBefore(widget.eventStartTime) &&
        now.isBefore(widget.eventEndTime);
  }

  /// True once the event has ended.
  bool get _isEventEnded => !DateTime.now().isBefore(widget.eventEndTime);

  Future<void> _loadBucket() async {
    setState(() => _isLoading = true);
    try {
      final bucket = await EventRepository.instance.getMomentBucket(
        widget.eventId,
      );
      if (mounted) {
        setState(() => _bucket = bucket);
      }
    } catch (e) {
      debugPrint('[MomentBucket] _loadBucket error: $e');
      if (mounted) AppToast.showError(context, 'Failed to load Moments.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _createBucket() async {
    setState(() => _isCreating = true);
    try {
      await EventRepository.instance.createMomentBucket(
        eventId: widget.eventId,
        createdById: widget.profileId,
      );
      await _loadBucket();
      if (mounted) AppToast.showSuccess(context, 'Moments album created!');
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Failed to create album.');
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _uploadPhoto() async {
    if (_bucket == null || !_isEventOngoing) return;

    // Enforce per-user photo cap.
    final count = await EventRepository.instance.getUserMomentCount(
      momentBucketId: _bucket!.id,
      uploadedById: widget.profileId,
    );
    if (count >= AppConstants.maxPhotosPerUserPerEvent) {
      if (mounted) {
        AppToast.showInfo(
          context,
          'You can only upload ${AppConstants.maxPhotosPerUserPerEvent} '
          'photos per event.',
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
      if (mounted) setState(() => _isUploading = false);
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

    // Only attended users and leaders can view the bucket.
    if (!widget.isAttended && !widget.isLeader) {
      return Scaffold(
        appBar: AppBar(title: Text('Moments · ${widget.eventTitle}')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: AppColors.grey),
              const SizedBox(height: 16),
              Text(
                'Attendance required',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Only checked-in attendees can view Moments.'),
            ],
          ),
        ),
      );
    }

    // Students lose Moments access once the event has finished.
    if (!widget.isLeader && _isEventEnded) {
      return Scaffold(
        appBar: AppBar(title: Text('Moments · ${widget.eventTitle}')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_clock_outlined,
                size: 64,
                color: AppColors.grey,
              ),
              const SizedBox(height: 16),
              Text(
                'Moments closed',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'You can only access Moments while the event is ongoing.',
                textAlign: TextAlign.center,
              ),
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

  /// FAB is only shown during the event so uploads are possible.
  Widget? _buildFab() {
    if (_bucket == null || !_isEventOngoing) return null;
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
    // No bucket created yet.
    if (_bucket == null) {
      if (widget.isLeader) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.photo_album_outlined,
                size: 64,
                color: AppColors.grey,
              ),
              const SizedBox(height: 16),
              Text(
                'No Moments album yet',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create an album so attendees can share event photos.',
              ),
              const SizedBox(height: 24),
              AppFilledButton(
                onPressed: _isCreating ? null : _createBucket,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.photo_library),
                    SizedBox(width: 8),
                    Text('Create Moments Album'),
                  ],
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
            const Icon(
              Icons.photo_library_outlined,
              size: 64,
              color: AppColors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No Moments album for this event',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
          ],
        ),
      );
    }

    // Bucket exists — show banner + photos.
    final photos = _bucket!.photos;
    return Column(
      children: [
        _buildTimingBanner(),
        Expanded(
          child: photos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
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
                      if (_isEventOngoing) ...[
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
                    // Leaders can delete any photo at any time.
                    // Regular attendees can only delete their own photo
                    // while the event is still running.
                    final canDelete =
                        widget.isLeader ||
                        (_isEventOngoing &&
                            photo.uploadedById == widget.profileId);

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

  Widget _buildTimingBanner() {
    if (_isEventOngoing) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: AppColors.brand.withValues(alpha: 0.1),
        child: const Row(
          children: [
            Icon(Icons.camera_alt_outlined, size: 14, color: AppColors.brand),
            SizedBox(width: 6),
            Text(
              'Event is live — upload your photos now',
              style: TextStyle(fontSize: 12, color: AppColors.brand),
            ),
          ],
        ),
      );
    }

    if (_isEventEnded) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: AppColors.grey.withValues(alpha: 0.15),
        child: Row(
          children: [
            const Icon(Icons.lock_clock, size: 14, color: AppColors.greyDark),
            const SizedBox(width: 6),
            Text(
              widget.isLeader
                  ? 'Event ended — you can still remove photos'
                  : 'Event ended — photos are view-only',
              style: const TextStyle(fontSize: 12, color: AppColors.greyDark),
            ),
          ],
        ),
      );
    }

    // Before event starts.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.grey.withValues(alpha: 0.15),
      child: const Row(
        children: [
          Icon(Icons.schedule, size: 14, color: AppColors.greyDark),
          SizedBox(width: 6),
          Text(
            'Uploads open once the event starts',
            style: TextStyle(fontSize: 12, color: AppColors.greyDark),
          ),
        ],
      ),
    );
  }
}
