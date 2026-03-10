library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../models/club_membership_model.dart';
import '../providers/providers.dart';
import '../repositories/club_repository.dart';
import '../../profile/providers/profile_provider.dart';
import '../../../shared/auth/screens/two_factor_screen.dart';

class LeadershipTransferScreen extends ConsumerStatefulWidget {
  const LeadershipTransferScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<LeadershipTransferScreen> createState() =>
      _LeadershipTransferScreenState();
}

class _LeadershipTransferScreenState
    extends ConsumerState<LeadershipTransferScreen> {
  String? _selectedMemberId;
  bool _isLoading = false;

  Future<void> _transfer() async {
    if (_selectedMemberId == null) return;

    // Navigate to 2FA verification first
    final email = SupabaseService.currentUser?.email ?? '';
    final verified = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TwoFactorScreen(email: email)),
    );
    if (verified != true || !mounted) return;

    final profile = ref.read(profileProvider).profile;
    if (profile == null) return;

    setState(() => _isLoading = true);
    try {
      await ClubRepository.instance.initiateLeadershipTransfer(
        clubId: widget.clubId,
        fromProfileId: profile.profileId,
        toProfileId: _selectedMemberId!,
      );
      if (mounted) {
        AppToast.showSuccess(
          context,
          'Leadership transfer initiated successfully',
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Transfer failed: $e');
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(clubMembersProvider(widget.clubId));
    final profile = ref.watch(profileProvider).profile;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Transfer Leadership')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_outlined,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This will transfer your president role to the selected member. This action requires 2FA verification.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: membersAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Failed to load members',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              data: (members) {
                final eligible = members
                    .where(
                      (m) =>
                          m.profileId != profile?.profileId &&
                          m.status == MembershipStatus.active,
                    )
                    .toList();

                if (eligible.isEmpty) {
                  return Center(
                    child: Text(
                      'No eligible members to transfer to',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: eligible.length,
                  itemBuilder: (_, i) {
                    final m = eligible[i];
                    final selected = m.profileId == _selectedMemberId;
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.brandLight,
                        backgroundImage: m.memberAvatarUrl != null
                            ? CachedNetworkImageProvider(m.memberAvatarUrl!)
                            : null,
                        child: m.memberAvatarUrl == null
                            ? Text(
                                (m.memberName?.isNotEmpty == true)
                                    ? m.memberName![0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand,
                                ),
                              )
                            : null,
                      ),
                      title: Text(m.memberName ?? 'Member'),
                      subtitle: Text(
                        m.role.displayName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.greyDark,
                        ),
                      ),
                      trailing: selected
                          ? const Icon(
                              Icons.check_circle,
                              color: AppColors.brand,
                            )
                          : null,
                      selected: selected,
                      selectedTileColor: AppColors.brandLight.withValues(
                        alpha: 0.3,
                      ),
                      onTap: () =>
                          setState(() => _selectedMemberId = m.profileId),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _selectedMemberId == null || _isLoading
                    ? null
                    : _transfer,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Transfer Leadership',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
