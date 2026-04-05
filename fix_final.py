import os

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, "r") as f:
    content = f.read()

content = content.replace("ref.listen<ChatState>(", "ref.listen<LeaderChatState>(")

if "club_providers.dart" not in content:
    content = content.replace("import '../providers/providers.dart';", "import '../providers/providers.dart';\nimport '../../club/providers/club_providers.dart';")

content = content.replace("const Wrap(\n            spacing", "Wrap(\n            spacing")
content = content.replace("children: const [", "children: [")

content = content.replace("leaderChatProvider(clubId)", "leaderChatProvider(widget.clubId)")

# But wait, inside _SuggestionChip I have `ref.read(leaderChatProvider(clubId!).notifier).sendMessage(label);`
# It's `clubId!`. So that wouldn't be affected by `leaderChatProvider(clubId)` replacement.
# Let's double check.

with open(path, "w") as f:
    f.write(content)

