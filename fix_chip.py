import os

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, 'r') as f:
    content = f.read()

# Fix _SuggestionChip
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

# Also fix `upcomingEvents` in `_parseRecommendations`
# Let's find it. It's likely line 292.
content = content.replace("      final event = upcomingEvents.where((e) => e.id == eventId).firstOrNull;", "")

# Also `textAlign` on Text inside _LeaderEmptyState
content = content.replace("textAlign: TextAlign.center,", "")

with open(path, 'w') as f:
    f.write(content)
