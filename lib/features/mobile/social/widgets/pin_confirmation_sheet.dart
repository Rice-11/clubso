library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/post_model.dart';
import '../repositories/social_repository.dart';

/// Bottom sheet shown when a leader pins a post.
///
/// Lists all currently pinned posts in the club with a remove button on each.
/// A "Proceed" button calls [onConfirmPin] to pin the new/selected post.
class PinConfirmationSheet extends StatefulWidget {
  const PinConfirmationSheet({
    required this.clubId,
    required this.onConfirmPin,
    super.key,
  });

  final String clubId;

  /// Callback invoked when the leader confirms the pin action.
  final Future<void> Function() onConfirmPin;

  static Future<void> show(
    BuildContext context, {
    required String clubId,
    required Future<void> Function() onConfirmPin,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => PinConfirmationSheet(
        clubId: clubId,
        onConfirmPin: onConfirmPin,
      ),
    );
  }

  @override
  State<PinConfirmationSheet> createState() => _PinConfirmationSheetState();
}

class _PinConfirmationSheetState extends State<PinConfirmationSheet> {
  List<PostModel>? _pinnedPosts;
  bool _loading = true;
  bool _confirming = false;
  final Set<String> _unpinning = {};

  @override
  void initState() {
    super.initState();
    _loadPinned();
  }

  Future<void> _loadPinned() async {
    try {
      final posts =
          await SocialRepository.instance.getPinnedPosts(widget.clubId);
      if (mounted) setState(() { _pinnedPosts = posts; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _pinnedPosts = []; _loading = false; });
    }
  }

  Future<void> _unpin(PostModel post) async {
    setState(() => _unpinning.add(post.id));
    try {
      await SocialRepository.instance
          .togglePinPost(postId: post.id, pin: false);
      if (mounted) {
        setState(() {
          _pinnedPosts = _pinnedPosts!.where((p) => p.id != post.id).toList();
          _unpinning.remove(post.id);
        });
      }
    } catch (e) {
      if (mounted) {
        _unpinning.remove(post.id);
        AppToast.showError(context, 'Failed to remove pin');
      }
    }
  }

  Future<void> _proceed() async {
    setState(() => _confirming = true);
    try {
      await widget.onConfirmPin();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        AppToast.showError(context, 'Failed to pin post');
        setState(() => _confirming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pinnedPosts = _pinnedPosts ?? [];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              const Icon(Icons.push_pin, size: 18, color: AppColors.brand),
              const SizedBox(width: 8),
              Text(
                'Pin Post',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pinned posts appear at the top of the club feed.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 16),

          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (pinnedPosts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'No posts are currently pinned.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            )
          else ...[
            Text(
              'Currently pinned — tap Remove to unpin:',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 6),
            ...pinnedPosts.map(
              (p) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.push_pin,
                  size: 16,
                  color: AppColors.brand,
                ),
                title: Text(
                  p.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                trailing: _unpinning.contains(p.id)
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          minimumSize: Size.zero,
                        ),
                        onPressed: () => _unpin(p),
                        child: const Text('Remove'),
                      ),
              ),
            ),
            const Divider(height: 24),
          ],

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _confirming ? null : _proceed,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                foregroundColor: AppColors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _confirming
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Proceed',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
