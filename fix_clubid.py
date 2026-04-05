import os

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, 'r') as f:
    content = f.read()

# Fix clubId inside state methods
content = content.replace("leaderChatProvider(clubId)", "leaderChatProvider(widget.clubId)")

# But wait, _SuggestionChip needs clubId not widget.clubId
old_chip = """class _SuggestionChip extends ConsumerWidget {
  const _SuggestionChip({required this.label, required this.icon, required this.clubId});

  final String label;
  final IconData icon;
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionChip(
      label: Text(label),
      avatar: Icon(icon, size: 16),
      onPressed: () {
        ref.read(leaderChatProvider(widget.clubId).notifier).sendMessage(label);
      },
    );
  }
}"""
new_chip = """class _SuggestionChip extends ConsumerWidget {
  const _SuggestionChip({required this.label, required this.icon, required this.clubId});

  final String label;
  final IconData icon;
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionChip(
      label: Text(label),
      avatar: Icon(icon, size: 16),
      onPressed: () {
        ref.read(leaderChatProvider(clubId).notifier).sendMessage(label);
      },
    );
  }
}"""
content = content.replace(old_chip, new_chip)

# Fix _LeaderEmptyState call (undefined_named_parameter clubId)
# Let's check _LeaderEmptyState definition
# Wait, I previously did `const _EmptyState()` replaced by `_LeaderEmptyState(clubId: widget.clubId)`.
# But wait! _LeaderEmptyState was maybe replaced incorrectly in my first script.
# Let's just find where `_LeaderEmptyState` is called and make sure it matches.
