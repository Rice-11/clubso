import os

with open("tmp_ai_screen.txt", 'r') as f:
    content = f.read()

# Replace class names
content = content.replace("AiAssistantScreen", "LeaderAssistantScreen")
content = content.replace("chatProvider", "leaderChatProvider(widget.clubId)")
content = content.replace("_EmptyState", "_LeaderEmptyState")
content = content.replace("import '../providers/chat_provider.dart';", "import '../providers/leader_chat_provider.dart';\nimport '../../club/providers/club_providers.dart';")

# Add clubId to widget
content = content.replace("const LeaderAssistantScreen({super.key});", "const LeaderAssistantScreen({super.key, required this.clubId});\n\n  final String clubId;")

# Replace title and empty state text
content = content.replace("Text('CLUBSO AI',", "Text('Event Planning Assistant',")
content = content.replace("btw, this chat stays on your phone only", "btw, this event planning chat stays on your phone only")
content = content.replace("ask me about clubs, events, whatever", "let's plan a great event for your club")

# Replace empty state widget to take clubAsync
old_empty_state = """class _LeaderEmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.smart_toy_outlined, size: 64, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            'hey',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'let's plan a great event for your club',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
        ],
      ),
    );
  }
}"""

new_empty_state = """class _LeaderEmptyState extends ConsumerWidget {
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
        ],
      ),
    );
  }
}"""
content = content.replace(old_empty_state, new_empty_state)
content = content.replace("_LeaderEmptyState()", "_LeaderEmptyState(clubId: widget.clubId)")

# Clean up the parsing (we don't need CLUB or EVENT markers anymore, only CREATE_EVENT)
old_parse = """  /// Parses [CLUB:id:name] and [EVENT:id:name] markers from AI response.
  List<Widget> _parseRecommendations(String content) {
    final cards = <Widget>[];
    final upcomingEvents = ref.read(leaderChatProvider(widget.clubId)).upcomingEvents;

    final clubRegex = RegExp(r'\[CLUB:([^:\]]+):([^\]]+)\]');
    for (final m in clubRegex.allMatches(content)) {
      final clubId = m.group(1)!.replaceAll(RegExp(r'[\[\]\s]'), '');
      cards.add(RecommendationCard(clubId: clubId, clubName: m.group(2)!));
    }

    final eventRegex = RegExp(r'\[EVENT:([^:\]]+):([^\]]+)\]');
    for (final m in eventRegex.allMatches(content)) {
      final eventId = m.group(1)!.replaceAll(RegExp(r'[\[\]\s]'), '');
      final eventName = m.group(2)!;
      // Look up the event in the cached catalog to enrich the card.
      final event = upcomingEvents.where((e) => e.id == eventId).firstOrNull;
      cards.add(
        EventRecommendationCard(
          eventId: eventId,
          eventName: eventName,
          startTime: event?.startTime,
          clubName: event?.clubName,
        ),
      );
    }

    final createEventRegex = RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true);
    for (final m in createEventRegex.allMatches(content)) {
      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }

    return cards;
  }"""

new_parse = """  /// Parses [CREATE_EVENT:clubId:json] markers from AI response.
  List<Widget> _parseRecommendations(String content) {
    final cards = <Widget>[];
    final createEventRegex = RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true);
    for (final m in createEventRegex.allMatches(content)) {
      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }
    return cards;
  }"""
content = content.replace(old_parse, new_parse)

old_display = """  String _displayText(String content) {
    return content
        .replaceAllMapped(
          RegExp(r'\[CLUB:[^:\]]+:([^\]]+)\]'),
          (m) => m.group(1)!,
        )
        .replaceAllMapped(
          RegExp(r'\[EVENT:[^:\]]+:([^\]]+)\]'),
          (m) => m.group(1)!,
        )
        .replaceAll(RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true), '')
        .trim();
  }"""

new_display = """  String _displayText(String content) {
    return content
        .replaceAll(RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true), '')
        .trim();
  }"""
content = content.replace(old_display, new_display)

with open("lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart", 'w') as f:
    f.write(content)

print("Created leader_assistant_screen.dart")
