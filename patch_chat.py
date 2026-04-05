import os

path = "lib/features/mobile/ai_assistant/providers/chat_provider.dart"

with open(path, 'r') as f:
    content = f.read()

# Insert leadership logic before the final return in _buildSystemPrompt
marker = "    return '''You are a chill student at $university who knows everything about clubs and events there. Text like a real person — not a bot, not customer support, not a salesman."

leadership_code = """
    // ── Leadership context ───────────────────────────────────────────────
    final leadershipClubs = myClubs
        .where((m) =>
            m.role == MembershipRole.president ||
            m.role == MembershipRole.vicePresident)
        .toList();

    String leadershipBlock = '';
    if (leadershipClubs.isNotEmpty) {
      final clubNames = leadershipClubs.map((m) => m.clubName).join(', ');
      leadershipBlock = '''

LEADERSHIP & EVENT PLANNING:
You are talking to a club President or Vice President. They lead: $clubNames.
If they want to organize or plan a new event for their club, act as an event planning assistant. 
Help them brainstorm details like the title, description, start time, end time, venue, capacity, and agenda.
Once the details are finalized and they are happy, you MUST offer to autofill the event creation form for them.
Say something like: "Great, I'm glad that the listing is to your liking. Do you want me to help you autofill the information for you to publish?"
If they say yes, output EXACTLY this marker on a new line (replace the values with the drafted details, use ISO8601 for dates, keep everything strictly as JSON inside the marker):
[CREATE_EVENT:club_id:{"title": "...", "description": "...", "capacity": 50, "startTime": "2026-05-15T18:00:00Z", "endTime": "2026-05-15T20:00:00Z", "venueName": "...", "agenda": "18:00 - Arrival\\n18:30 - Start"}]
(Replace club_id with the actual ID of their club).
Do not output raw JSON outside of this marker.
''';
    }

"""

new_marker = "    return '''You are a chill student at $university who knows everything about clubs and events there. Text like a real person — not a bot, not customer support, not a salesman.$leadershipBlock"

content = content.replace(marker, leadership_code + new_marker)

# Replace the marker parsing inside `_validateRecommendations` to prevent it from being stripped
# Actually, the marker stripping code only looks for `[EVENT:` and `[CLUB:`, so `[CREATE_EVENT:` should survive validation. But let's check `_validateRecommendations`.
# Wait, it doesn't strip unknown markers. So `[CREATE_EVENT:` is safe.

with open(path, 'w') as f:
    f.write(content)

print("Patch applied to chat_provider.")
