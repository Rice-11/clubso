/// Reusable poll voting widget used in both PostCard (feed) and
/// PostDetailScreen. Handles vote state via a two-tier cache:
/// 1. SharedPreferences (fast local hit on return visits)
/// 2. DB via `get_poll_vote` RPC (correct on first load / other devices)
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/post_model.dart';
import '../providers/social_providers.dart';
import '../repositories/social_repository.dart';

class PollVoteSection extends ConsumerStatefulWidget {
  const PollVoteSection({required this.post, super.key});

  final PostModel post;

  @override
  ConsumerState<PollVoteSection> createState() => _PollVoteSectionState();
}

class _PollVoteSectionState extends ConsumerState<PollVoteSection> {
  int? _votedIndex;
  bool _loadedVote = false;
  bool _isVoting = false;

  /// Local live copy of poll options — starts from widget.post.pollOptions,
  /// updated after a successful vote RPC call.
  late List<PollOption> _options;

  String get _profileId =>
      ref.read(profileProvider).profile?.profileId ?? '';

  String get _prefsKey => 'poll_vote_${_profileId}_${widget.post.id}';

  @override
  void initState() {
    super.initState();
    _options = widget.post.pollOptions;
    _loadVoteState();
  }

  @override
  void didUpdateWidget(PollVoteSection old) {
    super.didUpdateWidget(old);
    // Sync options if the parent rebuilt with fresher data (e.g. after another
    // user's vote propagated through FeedNotifier).
    if (old.post.id == widget.post.id && _votedIndex == null) {
      _options = widget.post.pollOptions;
    }
  }

  Future<void> _loadVoteState() async {
    // Tier 1: local cache (instant)
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getInt(_prefsKey);
    if (cached != null) {
      if (mounted) setState(() { _votedIndex = cached; _loadedVote = true; });
      return;
    }

    // Tier 2: DB (correct across devices / fresh installs)
    final profileId = ref.read(profileProvider).profile?.profileId ?? '';
    if (profileId.isEmpty) {
      if (mounted) setState(() => _loadedVote = true);
      return;
    }
    try {
      final idx = await SocialRepository.instance.getUserPollVote(
        postId: widget.post.id,
        voterProfileId: profileId,
      );
      if (mounted) setState(() { _votedIndex = idx; _loadedVote = true; });
    } catch (_) {
      if (mounted) setState(() => _loadedVote = true);
    }
  }

  Future<void> _vote(int index) async {
    if (_votedIndex != null || _isVoting) return;

    final profileId = ref.read(profileProvider).profile?.profileId ?? '';
    if (profileId.isEmpty) {
      AppToast.showError(context, 'You must be logged in to vote');
      return;
    }

    setState(() => _isVoting = true);
    try {
      final updatedOptions = await SocialRepository.instance.votePoll(
        postId: widget.post.id,
        optionIndex: index,
        voterProfileId: profileId,
      );

      // Cache locally so next cold start skips the DB round-trip
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefsKey, index);

      // Propagate to feed list so cards stay consistent
      ref.read(feedProvider.notifier).updatePollVote(
        widget.post.id,
        updatedOptions,
      );

      if (mounted) {
        setState(() {
          _votedIndex = index;
          _options = updatedOptions;
          _isVoting = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isVoting = false);
        AppToast.showError(context, 'Couldn\'t register your vote. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loadedVote) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final totalVotes = _options.fold<int>(0, (sum, o) => sum + o.votes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...List.generate(_options.length, (i) {
          final option = _options[i];
          final isSelected = _votedIndex == i;
          final pct = totalVotes > 0 ? option.votes / totalVotes : 0.0;
          final canTap = _votedIndex == null && !_isVoting;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: canTap ? () => _vote(i) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? AppColors.brand : AppColors.grey,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Stack(
                  children: [
                    // Progress bar fill
                    if (_votedIndex != null)
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: pct,
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.brand.withValues(alpha: 0.13)
                                  : AppColors.grey.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    // Option text + percentage
                    Row(
                      children: [
                        if (isSelected)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(
                              Icons.check_circle,
                              size: 14,
                              color: AppColors.brand,
                            ),
                          ),
                        Expanded(
                          child: Text(
                            option.text,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (_isVoting && _votedIndex == null)
                          const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else if (_votedIndex != null)
                          Text(
                            '${(pct * 100).round()}%',
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected
                                  ? AppColors.brandDark
                                  : AppColors.greyDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        // Total vote count
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            _votedIndex == null
                ? '$totalVotes ${totalVotes == 1 ? 'vote' : 'votes'}'
                : '$totalVotes ${totalVotes == 1 ? 'vote' : 'votes'} · You voted',
            style: TextStyle(fontSize: 11, color: AppColors.greyDark),
          ),
        ),
      ],
    );
  }
}
