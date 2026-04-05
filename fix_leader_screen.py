import os
import re

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, 'r') as f:
    content = f.read()

# Fix unescaped quote
content = content.replace("let's plan a great event for your club", "let\\'s plan a great event for your club")
content = content.replace("Let's plan a great event for your club", "Let\\'s plan a great event for your club")
content = content.replace("Text('let\\'s plan a great event for your club',", "Text('Let\\'s plan a great event for your club',")

# Fix _SuggestionChip using widget.clubId
# Change _SuggestionChip to accept clubId
old_chip = """class _SuggestionChip extends ConsumerWidget {
  const _SuggestionChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionChip(
      label: Text(label),
      avatar: Icon(icon, size: 16),
      onPressed: () {
        ref.read(leaderChatProvider(widget.clubId).notifier).send(label);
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
        ref.read(leaderChatProvider(clubId).notifier).send(label);
      },
    );
  }
}"""
content = content.replace(old_chip, new_chip)

# Also update calls to _SuggestionChip
content = re.sub(r'(_SuggestionChip\(\s*label: [^,]+,\s*icon: [^,]+)', r'\1, clubId: widget.clubId', content)

# Fix empty state call
content = content.replace("_LeaderEmptyState()", "_LeaderEmptyState(clubId: widget.clubId)")

with open(path, 'w') as f:
    f.write(content)
