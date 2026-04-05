import os
import re

with open("tmp_ai_screen.txt", "r") as f:
    text = f.read()

# 1. Class name replacements
text = text.replace("AiAssistantScreen", "LeaderAssistantScreen")
text = text.replace("chatProvider", "leaderChatProvider(widget.clubId)")
text = text.replace("import '../providers/chat_provider.dart';", "import '../providers/providers.dart';\nimport '../../club/providers/club_providers.dart';")
text = text.replace("const LeaderAssistantScreen({super.key});", "const LeaderAssistantScreen({super.key, required this.clubId});\n\n  final String clubId;")

# 2. Text/String replacements
text = text.replace("Text('CLUBSO AI',", "Text('Event Planning Assistant',")
text = text.replace("btw, this chat stays on your phone only", "btw, this event planning chat stays on your phone only")

# 3. Replace _EmptyState definition with _LeaderEmptyState
empty_state_old = r"class _EmptyState extends StatelessWidget \{.*?\n\}"
empty_state_new = """class _LeaderEmptyState extends ConsumerWidget {
  const _LeaderEmptyState({required this.clubId});
  final String clubId;
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final clubAsync = ref.watch(clubDetailProvider(clubId));
    final clubName = clubAsync.valueOrNull?.name ?? 'your club';
    
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.event_note_outlined, size: 64, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            'Event Planner for $clubName',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Let\\'s plan a great event for your club',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 24),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _SuggestionChip(
                label: 'Brainstorm an event',
                icon: Icons.lightbulb_outline,
              ),
              _SuggestionChip(
                label: 'Create an event',
                icon: Icons.add_circle_outline,
              ),
            ],
          ),
        ],
      ),
    );
  }
}"""
text = re.sub(r'class _EmptyState extends StatelessWidget \{.*?(?=class _StreamingBubble)', empty_state_new + '\n\n', text, flags=re.DOTALL)
text = text.replace("_EmptyState()", "_LeaderEmptyState(clubId: widget.clubId)")

# 4. _parseRecommendations simplified
parse_old = r'  List<Widget> _parseRecommendations\(String content\) \{.*?\n  \}'
parse_new = """  List<Widget> _parseRecommendations(String content) {
    final cards = <Widget>[];
    final createEventRegex = RegExp(r'\\[CREATE_EVENT:([^:]+):(.+?)\\]', dotAll: true);
    for (final m in createEventRegex.allMatches(content)) {
      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }
    return cards;
  }"""
text = re.sub(parse_old, parse_new, text, flags=re.DOTALL)

# 5. _displayText simplified
disp_old = r'  String _displayText\(String content\) \{.*?\n  \}'
disp_new = """  String _displayText(String content) {
    return content
        .replaceAll(RegExp(r'\\[CREATE_EVENT:([^:]+):(.+?)\\]', dotAll: true), '')
        .trim();
  }"""
text = re.sub(disp_old, disp_new, text, flags=re.DOTALL)

# 6. Fix _SuggestionChip
chip_old = r'class _SuggestionChip extends ConsumerWidget \{.*?\n\}'
chip_new = """class _SuggestionChip extends ConsumerWidget {
  const _SuggestionChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // In _LeaderEmptyState, clubId is available, but wait, _SuggestionChip needs it.
    // Actually, I'll just change the state method to read it from an inherited context if possible, 
    // or just pass clubId to _SuggestionChip.
    return const SizedBox.shrink(); // I'll fix this below
  }
}"""
# Let's write the real chip_new
chip_new = """class _SuggestionChip extends ConsumerWidget {
  const _SuggestionChip({required this.label, required this.icon, this.clubId});

  final String label;
  final IconData icon;
  final String? clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionChip(
      label: Text(label),
      avatar: Icon(icon, size: 16),
      onPressed: () {
        if (clubId != null) {
          ref.read(leaderChatProvider(clubId!).notifier).sendMessage(label);
        }
      },
    );
  }
}"""
text = re.sub(chip_old, chip_new, text, flags=re.DOTALL)

# Fix chip usages in _LeaderEmptyState
text = text.replace("              _SuggestionChip(\n                label: 'Brainstorm an event',\n                icon: Icons.lightbulb_outline,\n              ),", "              _SuggestionChip(\n                label: 'Brainstorm an event',\n                icon: Icons.lightbulb_outline,\n                clubId: clubId,\n              ),")
text = text.replace("              _SuggestionChip(\n                label: 'Create an event',\n                icon: Icons.add_circle_outline,\n              ),", "              _SuggestionChip(\n                label: 'Create an event',\n                icon: Icons.add_circle_outline,\n                clubId: clubId,\n              ),")

with open("lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart", "w") as f:
    f.write(text)

