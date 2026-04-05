import os

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, 'r') as f:
    content = f.read()

# Fix _parseRecommendations
old_parse = """  /// Parses [CREATE_EVENT:clubId:json] markers from AI response.
  List<Widget> _parseRecommendations(String content) {
    final cards = <Widget>[];
    

    final eventRegex = RegExp(r'\\[EVENT:([^\:\\]]+):([^\\]]+)\\]');
    for (final m in eventRegex.allMatches(content)) {
      final eventId = m.group(1)!.replaceAll(RegExp(r'[\\[\\]\\s]'), '');
      final eventName = m.group(2)!;
      // Look up the event in the cached catalog to enrich the card.
      
      cards.add(
        EventRecommendationCard(
          eventId: eventId,
          eventName: eventName,
          startTime: event?.startTime,
          clubName: event?.clubName,
        ),
      );
    }

    final createEventRegex = RegExp(r'\\[CREATE_EVENT:([^:]+):(.+?)\\]', dotAll: true);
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
    final createEventRegex = RegExp(r'\\[CREATE_EVENT:([^:]+):(.+?)\\]', dotAll: true);
    for (final m in createEventRegex.allMatches(content)) {
      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }
    return cards;
  }"""

import re
# Remove all old regex parsing logic that isn't needed
content = re.sub(r'    final clubRegex.*?return cards;\n  }', new_parse, content, flags=re.DOTALL)
content = re.sub(r'    final eventRegex.*?return cards;\n  }', new_parse, content, flags=re.DOTALL)

# Add imports
if "club_providers.dart" not in content:
    content = content.replace("import '../providers/providers.dart';", "import '../providers/providers.dart';\nimport '../../club/providers/club_providers.dart';")

# Fix _SuggestionChip widget.clubId
old_chip = "ref.read(leaderChatProvider(widget.clubId).notifier).sendMessage(label);"
new_chip = "ref.read(leaderChatProvider(clubId).notifier).sendMessage(label);"
content = content.replace(old_chip, new_chip)

with open(path, 'w') as f:
    f.write(content)

