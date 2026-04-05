import os

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, 'r') as f:
    content = f.read()

old_block = """    final createEventRegex = RegExp(r'\\[CREATE_EVENT:([^:]+):(.+?)\\]', dotAll: true);
    for (final m in createEventRegex.allMatches(content)) {
      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }

    class _LeaderEmptyState extends ConsumerWidget {
      const _LeaderEmptyState({required this.clubId});
      final String clubId;

      @override
      Widget build(BuildContext context, WidgetRef ref) {"""

new_block = """    final createEventRegex = RegExp(r'\\[CREATE_EVENT:([^:]+):(.+?)\\]', dotAll: true);
    for (final m in createEventRegex.allMatches(content)) {
      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }

    return cards;
  }
}

class _LeaderEmptyState extends ConsumerWidget {
  const _LeaderEmptyState({required this.clubId});
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {"""

content = content.replace(old_block, new_block)

# Fix indentation of the rest of the class
import re
content = re.sub(r'      const _LeaderEmptyState', r'  const _LeaderEmptyState', content)
content = re.sub(r'      final String clubId;', r'  final String clubId;', content)
content = re.sub(r'      @override\n      Widget build\(', r'  @override\n  Widget build(', content)

with open(path, 'w') as f:
    f.write(content)

