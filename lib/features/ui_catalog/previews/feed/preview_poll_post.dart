/// Preview: Poll Post — fully interactive mock, zero backend calls.
///
/// Shows three scenarios side-by-side:
///  1. Fresh poll — no votes yet, user can pick an option.
///  2. Voted poll — user has already voted, results + percentages shown.
///  3. Close race — tight split to stress-test the progress bar rendering.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

// ── Mock data ────────────────────────────────────────────────────────────────

class _MockOption {
  const _MockOption(this.text, this.votes);
  final String text;
  final int votes;
}

class _MockPoll {
  const _MockPoll({
    required this.clubName,
    required this.clubInitial,
    required this.timeAgo,
    required this.question,
    required this.options,
    this.preVotedIndex,
  });

  final String clubName;
  final String clubInitial;
  final String timeAgo;
  final String question;
  final List<_MockOption> options;

  /// Non-null → this poll starts in the "already voted" state.
  final int? preVotedIndex;
}

const _polls = [
  _MockPoll(
    clubName: 'Tech Society',
    clubInitial: 'T',
    timeAgo: '30m ago',
    question: 'Which tech topic should we cover in our next workshop?',
    options: [
      _MockOption('Flutter & Dart', 0),
      _MockOption('AI / Machine Learning', 0),
      _MockOption('Web3 & Blockchain', 0),
      _MockOption('DevOps & Cloud', 0),
    ],
  ),
  _MockPoll(
    clubName: 'Photography Club',
    clubInitial: 'P',
    timeAgo: '3h ago',
    question: 'Where should we host our end-of-semester photo exhibition?',
    options: [
      _MockOption('Main hall atrium', 47),
      _MockOption('Library gallery wall', 31),
      _MockOption('Outdoor courtyard', 22),
    ],
    preVotedIndex: 0,
  ),
  _MockPoll(
    clubName: 'Debate Society',
    clubInitial: 'D',
    timeAgo: '1d ago',
    question: 'This house believes remote work is more productive than office work. Which side do you take?',
    options: [
      _MockOption('Proposition — remote is better', 51),
      _MockOption('Opposition — office is better', 49),
    ],
    preVotedIndex: 1,
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class PreviewPollPost extends StatefulWidget {
  const PreviewPollPost({super.key});

  @override
  State<PreviewPollPost> createState() => _PreviewPollPostState();
}

class _PreviewPollPostState extends State<PreviewPollPost> {
  // Per-poll voted index — starts from preVotedIndex
  late final List<int?> _votes;

  @override
  void initState() {
    super.initState();
    _votes = _polls.map((p) => p.preVotedIndex).toList();
  }

  void _vote(int pollIndex, int optionIndex) {
    if (_votes[pollIndex] != null) return;
    setState(() => _votes[pollIndex] = optionIndex);
  }

  void _resetVote(int pollIndex) {
    setState(() => _votes[pollIndex] = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Preview: Poll Post'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          // State legend
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Wrap(
              spacing: 12,
              children: const [
                _LegendChip(color: AppColors.brand, label: 'Voted (selected)'),
                _LegendChip(color: AppColors.greyDark, label: 'Voted (other)'),
                _LegendChip(color: AppColors.grey, label: 'Not yet voted'),
              ],
            ),
          ),

          ...List.generate(_polls.length, (i) {
            final poll = _polls[i];
            final voted = _votes[i];
            return _PollCard(
              poll: poll,
              votedIndex: voted,
              onVote: (optIdx) => _vote(i, optIdx),
              onReset: () => _resetVote(i),
            );
          }),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Poll card ────────────────────────────────────────────────────────────────

class _PollCard extends StatelessWidget {
  const _PollCard({
    required this.poll,
    required this.votedIndex,
    required this.onVote,
    required this.onReset,
  });

  final _MockPoll poll;
  final int? votedIndex;
  final void Function(int) onVote;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasVoted = votedIndex != null;

    // Compute live vote counts (add 1 to chosen option for "this session")
    final liveCounts = List<int>.from(
      poll.options.map((o) => o.votes),
    );
    if (hasVoted) liveCounts[votedIndex!] += 1;
    final totalVotes = liveCounts.fold<int>(0, (s, v) => s + v);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ───────────────────────────────────────────
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.brandLight,
                  child: Text(
                    poll.clubInitial,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poll.clubName,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        poll.timeAgo,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
                // Poll badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.greyDark.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Poll',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.greyDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Question ──────────────────────────────────────────
            Text(poll.question, style: theme.textTheme.bodyMedium),

            const SizedBox(height: 12),

            // ── Options ───────────────────────────────────────────
            ...List.generate(poll.options.length, (i) {
              final option = poll.options[i];
              final isSelected = votedIndex == i;
              final voteCount = liveCounts[i];
              final pct = totalVotes > 0 ? voteCount / totalVotes : 0.0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: !hasVoted ? () => onVote(i) : null,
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
                        color: isSelected
                            ? AppColors.brand
                            : AppColors.grey,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Progress bar fill
                        if (hasVoted)
                          Positioned.fill(
                            child: LayoutBuilder(
                              builder: (_, constraints) =>
                                  FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: pct,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.brand.withValues(
                                                alpha: 0.13,
                                              )
                                            : AppColors.grey.withValues(
                                                alpha: 0.5,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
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
                            if (hasVoted)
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

            // ── Footer: vote count + reset ────────────────────────
            Row(
              children: [
                Text(
                  hasVoted
                      ? '$totalVotes ${totalVotes == 1 ? 'vote' : 'votes'} · You voted'
                      : '$totalVotes ${totalVotes == 1 ? 'vote' : 'votes'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.greyDark,
                  ),
                ),
                const Spacer(),
                if (hasVoted)
                  TextButton.icon(
                    onPressed: onReset,
                    icon: const Icon(Icons.refresh, size: 14),
                    label: const Text('Reset'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.greyDark,
                      textStyle: const TextStyle(fontSize: 11),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Legend chip ───────────────────────────────────────────────────────────────

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.25),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
        ),
      ],
    );
  }
}
