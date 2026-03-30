import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// Mock photo grid items (coloured containers as stand-ins)
const _kPhotoColors = [
  Color(0xFF8AB8A0),
  Color(0xFF5B9279),
  Color(0xFFB8D4C8),
  Color(0xFF7DA899),
  Color(0xFF4A8B72),
  Color(0xFFCCE5DC),
  Color(0xFF6CAF90),
  Color(0xFF3D7A62),
  Color(0xFFAFD2C4),
];

class PreviewMomentBucket extends StatelessWidget {
  const PreviewMomentBucket({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moments · Annual Hackathon 2025'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: AppColors.brand,
        child: const Icon(
          Icons.add_photo_alternate,
          color: AppColors.black,
        ),
      ),
      body: Column(
        children: [
          // Event live banner
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.brand.withValues(alpha: 0.1),
            child: const Row(
              children: [
                Icon(
                  Icons.camera_alt_outlined,
                  size: 14,
                  color: AppColors.brand,
                ),
                SizedBox(width: 6),
                Text(
                  'Event is live — upload your photos now',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.brand,
                  ),
                ),
              ],
            ),
          ),

          // Photo grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: _kPhotoColors.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => _showPhotoDetail(context, index),
                  onLongPress: () => _showDeleteDialog(context),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      color: _kPhotoColors[index],
                      child: Center(
                        child: Icon(
                          Icons.photo_camera_outlined,
                          color: Colors.white.withValues(alpha: 0.6),
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showPhotoDetail(BuildContext context, int index) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  color: _kPhotoColors[index],
                  child: Center(
                    child: Icon(
                      Icons.photo_camera_outlined,
                      color: Colors.white.withValues(alpha: 0.7),
                      size: 64,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this photo?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
