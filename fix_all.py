import os

# Fix provider
prov_path = "lib/features/mobile/ai_assistant/providers/leader_chat_provider.dart"
with open(prov_path, "r") as f:
    prov = f.read()

prov = prov.replace("Future<void> send(String text) async {", "Future<void> sendMessage(String text) async {")
with open(prov_path, "w") as f:
    f.write(prov)

# Fix screen
scr_path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(scr_path, "r") as f:
    scr = f.read()

# 1. argument_type_not_assignable
scr = scr.replace("ref.listen<ChatState>(", "ref.listen<LeaderChatState>(")

# 2. upcomingEvents is not needed in _parseRecommendations anymore
old_parse = """  /// Parses [CREATE_EVENT:clubId:json] markers from AI response.
  List<Widget> _parseRecommendations(String content) {
    final cards = <Widget>[];
    final upcomingEvents = ref.read(leaderChatProvider(widget.clubId)).upcomingEvents;"""
new_parse = """  /// Parses [CREATE_EVENT:clubId:json] markers from AI response.
  List<Widget> _parseRecommendations(String content) {
    final cards = <Widget>[];"""
scr = scr.replace(old_parse, new_parse)
# If it wasn't replaced because of formatting, just remove the line
scr = scr.replace("final upcomingEvents = ref.read(leaderChatProvider(widget.clubId)).upcomingEvents;", "")

# 3. undefined_named_parameter clubId around 157. That is _LeaderEmptyState. 
# Wait, I defined _LeaderEmptyState with `const _LeaderEmptyState({required this.clubId});`
# Oh wait, maybe `_EmptyState` was replaced with `_LeaderEmptyState`, but `const _EmptyState()` became `_LeaderEmptyState(clubId: widget.clubId)`.
# Did I miss something? 

# 4. _SuggestionChip widget.clubId
scr = scr.replace("leaderChatProvider(widget.clubId).notifier", "leaderChatProvider(clubId).notifier")
scr = scr.replace("send(label)", "sendMessage(label)")

with open(scr_path, "w") as f:
    f.write(scr)

