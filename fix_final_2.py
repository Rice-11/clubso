import os

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, "r") as f:
    content = f.read()

# valueOrNull -> value
content = content.replace("clubAsync.valueOrNull", "clubAsync.value")

with open(path, "w") as f:
    f.write(content)

