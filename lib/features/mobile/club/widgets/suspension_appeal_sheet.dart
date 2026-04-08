library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/pulse_loading_button.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/providers.dart';

class SuspensionAppealSheet extends ConsumerStatefulWidget {
  const SuspensionAppealSheet({required this.clubId, super.key});

  final String clubId;

  static Future<void> show(BuildContext context, String clubId) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SuspensionAppealSheet(clubId: clubId),
    );
  }

  @override
  ConsumerState<SuspensionAppealSheet> createState() =>
      _SuspensionAppealSheetState();
}

class _SuspensionAppealSheetState
    extends ConsumerState<SuspensionAppealSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _submit() async {
    final reason = _controller.text.trim();
    if (reason.isEmpty) {
      AppToast.showError(context, 'Please write your appeal first');
      return false;
    }

    final profile = ref.read(profileProvider).profile;
    if (profile == null) return false;

    final ok = await ref.read(suspensionAppealProvider.notifier).submit(
      clubId: widget.clubId,
      profileId: profile.profileId,
      reason: reason,
    );

    if (ok && mounted) {
      ref.invalidate(
        pendingAppealProvider((
          clubId: widget.clubId,
          profileId: profile.profileId,
        )),
      );
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) {
        AppToast.showSuccess(context, 'Appeal submitted successfully');
        Navigator.pop(context);
      }
    }
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    ref.listen(suspensionAppealProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Submit an Appeal',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Explain why you believe this suspension should be reconsidered. '
              'Your appeal will be reviewed by the university admin.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _controller,
              maxLines: 5,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Describe the reason for your appeal...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),

            PulseLoadingButton(
              text: 'Submit Appeal',
              successText: 'Submitted!',
              failureText: 'Failed — try again',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
